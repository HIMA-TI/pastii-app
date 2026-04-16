import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// ============================================================
// SEND-PIKET-NOTIFICATION Edge Function
// Dipanggil oleh pg_cron setiap 19:00 WIB (12:00 UTC).
// Logika:
//   1. Query piket_schedules untuk jadwal BESOK (H+1).
//   2. Ambil division_id yang bertugas besok.
//   3. Query profiles untuk FCM token anggota divisi tersebut.
//   4. Kirim push notification via FCM v1 API.
// ============================================================

// ─── Helper: Get OAuth2 Access Token via Service Account JWT ───────────────

async function getFirebaseAccessToken(serviceAccountJson: string): Promise<string> {
  const serviceAccount = JSON.parse(serviceAccountJson);
  const now = Math.floor(Date.now() / 1000);
  const expiry = now + 3600;

  const header = { alg: "RS256", typ: "JWT" };
  const claimSet = {
    iss: serviceAccount.client_email,
    scope: "https://www.googleapis.com/auth/cloud-platform",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: expiry,
  };

  const encodeBase64Url = (data: object) =>
    btoa(JSON.stringify(data))
      .replace(/=/g, "")
      .replace(/\+/g, "-")
      .replace(/\//g, "_");

  const headerB64 = encodeBase64Url(header);
  const claimB64 = encodeBase64Url(claimSet);
  const signingInput = `${headerB64}.${claimB64}`;

  const privateKeyPem = serviceAccount.private_key;
  const pemBody = privateKeyPem
    .replace("-----BEGIN PRIVATE KEY-----", "")
    .replace("-----END PRIVATE KEY-----", "")
    .replace(/\n/g, "");
  const binaryKey = Uint8Array.from(atob(pemBody), (c) => c.charCodeAt(0));

  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    binaryKey.buffer,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"]
  );

  const encoder = new TextEncoder();
  const signatureBuffer = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    encoder.encode(signingInput)
  );

  const signatureB64 = btoa(
    String.fromCharCode(...new Uint8Array(signatureBuffer))
  )
    .replace(/=/g, "")
    .replace(/\+/g, "-")
    .replace(/\//g, "_");

  const jwt = `${signingInput}.${signatureB64}`;

  const tokenResponse = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });

  if (!tokenResponse.ok) {
    const err = await tokenResponse.text();
    throw new Error(`Failed to get Firebase access token: ${err}`);
  }

  const tokenData = await tokenResponse.json();
  return tokenData.access_token;
}

// ─── Helper: Send FCM Notification (FCM v1 API) ────────────────────────────

async function sendFcmNotification(
  projectId: string,
  accessToken: string,
  fcmToken: string,
  title: string,
  body: string
): Promise<{ token: string; success: boolean; error?: string }> {
  const fcmUrl = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;

  const messagePayload = {
    message: {
      token: fcmToken,
      notification: { title, body },
      data: {
        type: "piket_reminder",
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "HIGH",
        notification: { channel_id: "hima_ti_events" },
      },
    },
  };

  const response = await fetch(fcmUrl, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(messagePayload),
  });

  if (!response.ok) {
    const errorBody = await response.text();
    return { token: fcmToken, success: false, error: errorBody };
  }

  return { token: fcmToken, success: true };
}

// ─── Main Handler ──────────────────────────────────────────────────────────

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  try {
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );

    // ── 1. Hitung tanggal BESOK (H+1) dalam timezone WIB ─────────────────
    const nowUtc = new Date();
    // WIB = UTC+7
    const nowWib = new Date(nowUtc.getTime() + 7 * 60 * 60 * 1000);
    const tomorrowWib = new Date(nowWib);
    tomorrowWib.setDate(tomorrowWib.getDate() + 1);

    // Format: YYYY-MM-DD
    const tomorrowStr = tomorrowWib.toISOString().split("T")[0];

    console.log(`Checking piket schedules for: ${tomorrowStr}`);

    // ── 2. Query piket_schedules untuk besok ──────────────────────────────
    const { data: schedules, error: scheduleError } = await supabaseAdmin
      .from("piket_schedules")
      .select("id, division_id, divisions(name)")
      .eq("date", tomorrowStr);

    if (scheduleError) {
      throw new Error(`Error fetching schedules: ${scheduleError.message}`);
    }

    if (!schedules || schedules.length === 0) {
      console.log("No piket schedules found for tomorrow. Skipping.");
      return new Response(
        JSON.stringify({ message: "No piket scheduled for tomorrow" }),
        { status: 200, headers: { "Content-Type": "application/json" } }
      );
    }

    const firebaseProjectId = Deno.env.get("FIREBASE_PROJECT_ID") ?? "";
    const serviceAccountJson =
      Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "";

    if (!firebaseProjectId || !serviceAccountJson) {
      throw new Error(
        "Missing FIREBASE_PROJECT_ID or FIREBASE_SERVICE_ACCOUNT_JSON env var."
      );
    }

    const accessToken = await getFirebaseAccessToken(serviceAccountJson);

    let totalSuccess = 0;
    let totalFailure = 0;

    // ── 3. Untuk setiap divisi yang bertugas besok ────────────────────────
    for (const schedule of schedules) {
      const divisionName =
        (schedule.divisions as { name: string } | null)?.name ?? "Divisi";
      const divisionId = schedule.division_id;

      // Query FCM tokens anggota divisi tersebut
      const { data: profiles, error: profilesError } = await supabaseAdmin
        .from("profiles")
        .select("fcm_token")
        .eq("division_id", divisionId)
        .not("fcm_token", "is", null)
        .neq("fcm_token", "");

      if (profilesError) {
        console.error(
          `Error fetching profiles for division ${divisionId}: ${profilesError.message}`
        );
        continue;
      }

      const tokens = (profiles ?? [])
        .map((p: { fcm_token: string | null }) => p.fcm_token)
        .filter(Boolean) as string[];

      const uniqueTokens = [...new Set(tokens)];

      if (uniqueTokens.length === 0) {
        console.log(`No FCM tokens for division ${divisionName}. Skipping.`);
        continue;
      }

      const notifTitle = "🧹 Jangan Lupa Piket Besok!";
      const notifBody = `Halo divisi ${divisionName}, besok jadwal kalian piket sekre ya. Jangan lupa datang dan bersihin basecamp kita!`;

      console.log(
        `Sending piket notification to ${uniqueTokens.length} members of divisi ${divisionName}...`
      );

      // ── 4. Kirim FCM notification ── ─────────────────────────────────
      const results = await Promise.allSettled(
        uniqueTokens.map((token) =>
          sendFcmNotification(
            firebaseProjectId,
            accessToken,
            token,
            notifTitle,
            notifBody
          )
        )
      );

      results.forEach((res) => {
        if (res.status === "fulfilled" && res.value.success) {
          totalSuccess++;
        } else {
          totalFailure++;
          if (res.status === "rejected") {
            console.error("FCM send error:", res.reason);
          } else if (res.status === "fulfilled") {
            console.error("FCM send failed:", res.value.error);
          }
        }
      });
    }

    console.log(
      `Piket notification complete. Success: ${totalSuccess}, Failed: ${totalFailure}`
    );

    return new Response(
      JSON.stringify({
        message: "Piket notification dispatch complete",
        type: "piket_reminder",
        schedulesCount: schedules.length,
        totalSuccess,
        totalFailure,
      }),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  } catch (err) {
    const errorMessage = err instanceof Error ? err.message : String(err);
    console.error("Edge Function Error:", errorMessage);
    return new Response(
      JSON.stringify({ error: errorMessage }),
      { status: 500, headers: { "Content-Type": "application/json" } }
    );
  }
});
