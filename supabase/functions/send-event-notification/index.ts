import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// ============================================================
// TYPE DEFINITIONS
// ============================================================

interface WebhookPayload {
  type: "INSERT" | "UPDATE" | "DELETE";
  table: string;
  record: EventRecord;
  schema: string;
  old_record: null | EventRecord;
}

interface EventRecord {
  id: string;
  title: string;
  description: string;
  date: string;
  location?: string;
}

interface CronGreetingPayload {
  type: "greeting";
  timeOfDay: "morning" | "night";
}

interface CronReminderPayload {
  type: "reminder";
  record: EventRecord;
}

type FunctionPayload = WebhookPayload | CronGreetingPayload | CronReminderPayload;

// ============================================================
// HELPER: Get OAuth2 Access Token for FCM via Service Account
// This uses the RS256 JWT signing approach required by Google APIs.
// ============================================================

async function getFirebaseAccessToken(serviceAccountJson: string): Promise<string> {
  const serviceAccount = JSON.parse(serviceAccountJson);

  const now = Math.floor(Date.now() / 1000);
  const expiry = now + 3600; // 1 hour

  // Build the JWT Header and Claim Set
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

  // Import the private key from the service account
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

  // Sign the JWT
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

  // Exchange JWT for an Access Token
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

// ============================================================
// HELPER: Send FCM Notification to a Single Token (FCM v1 API)
// ============================================================

async function sendFcmNotification(
  projectId: string,
  accessToken: string,
  fcmToken: string,
  title: string,
  body: string,
  eventId: string,
  notificationType: string
): Promise<{ token: string; success: boolean; error?: string }> {
  const fcmUrl = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;

  const messagePayload = {
    message: {
      token: fcmToken,
      notification: {
        title: title,
        body: body,
      },
      data: {
        event_id: String(eventId || ""), // Pastikan casting ke String untuk spesifikasi payload FCM v1
        type: String(notificationType),
        click_action: String("FLUTTER_NOTIFICATION_CLICK"),
      },
      android: {
        priority: "HIGH",
        notification: {
          channel_id: "hima_ti_events",
        },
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

// ============================================================
// MAIN EDGE FUNCTION HANDLER
// ============================================================

Deno.serve(async (req) => {
  // Hanya menerima HTTP POST (dari antrian Webhook / pg_net)
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  try {
    const payload: FunctionPayload = await req.json();

    let notificationTitle = "";
    let notificationBody = "";
    let eventId = "";
    let notificationType = "";

    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );

    // 1. ANALISIS ROUTING & PENENTUAN PAYLOAD BERDASAR JENIS
    if (payload.type === "INSERT" && (payload as WebhookPayload).table === "events") {
      const record = (payload as WebhookPayload).record;
      notificationTitle = `Ada event baru nih: ${record.title}`;
      const fallbackLoc = record.location || "kampus";
      notificationBody = `Bakal diadain di ${fallbackLoc}. Jangan sampai kelewat ya!`;
      eventId = record.id;
      notificationType = "new_event";
    } else if (payload.type === "reminder") {
      const targetTime = new Date(Date.now() + 10 * 60 * 1000);
      const startTime = new Date(targetTime);
      startTime.setSeconds(0, 0);
      const endTime = new Date(targetTime);
      endTime.setSeconds(59, 999);

      const { data: reminderEvents, error } = await supabaseAdmin
        .from("events")
        .select("*")
        .gte("start_time", startTime.toISOString())
        .lte("start_time", endTime.toISOString());

      if (error || !reminderEvents || reminderEvents.length === 0) {
        return new Response(
          JSON.stringify({ message: "No upcoming events in exactly 10 mins" }),
          { status: 200 }
        );
      }

      const record = reminderEvents[0];
      notificationTitle = `⏰ 10 Menit Lagi!`;
      const fallbackLoc = record.location || "kampus";
      notificationBody = `Siap-siap! ${record.title} mau mulai di ${fallbackLoc}. Gas merapat sekarang, jangan sampai telat!`;
      eventId = record.id;
      notificationType = "reminder";
    } else if (payload.type === "greeting") {
      if (payload.timeOfDay === "morning") {
        notificationTitle = `Pagi, pejuang TI! ☕`;
        notificationBody = `Jangan lupa cek jadwal ngampus atau piket hari ini ya. Semangat ngodingnya!`;
      } else if (payload.timeOfDay === "night") {
        notificationTitle = `Udah malem nih, waktunya istirahat ngelepas penat.`;
        notificationBody = `Besok kita gas lagi. Have a good rest!`;
      } else {
        // EARLY RETURN jika parameter string tidak dikenali (mencegah loop / error)
        return new Response(
          JSON.stringify({ message: "Ignored: unknown greeting timeOfDay" }),
          { status: 200 }
        );
      }
      notificationType = "greeting";
    } else {
      // 2. EARLY RETURN untuk tipe diluar insert/reminder/greeting yang tidak diperuntukkan bagi fungsi ini
      return new Response(
        JSON.stringify({ message: "Ignored: uncaught payload type" }),
        { status: 200 }
      );
    }

    // 3. OPTIMASI DATABASE & PENGAMBILAN FCM TOKENS
    const { data: profiles, error: profilesError } = await supabaseAdmin
      .from("profiles")
      .select("fcm_token")
      .not("fcm_token", "is", null)
      .neq("fcm_token", "");

    if (profilesError) {
      throw new Error(`Failed to fetch FCM tokens: ${profilesError.message}`);
    }

    const tokens = (profiles ?? [])
      .map((p: { fcm_token: string | null }) => p.fcm_token)
      .filter(Boolean) as string[];

    // Memastikan tidak ada token duplikat agar API Firebase tidak dikirim lebih dari 1 per token
    const uniqueTokens = [...new Set(tokens)];

    // EARLY RETURN #2 (Jika tidak ada token yang perlu dinotifikasikan)
    if (uniqueTokens.length === 0) {
      console.log("No FCM tokens found. Skipping notification.");
      return new Response(
        JSON.stringify({ message: "No devices to notify" }),
        { status: 200, headers: { "Content-Type": "application/json" } }
      );
    }

    console.log(
      `Dispatching "${notificationType}" notifications to ${uniqueTokens.length} unique devices...`
    );

    const firebaseProjectId = Deno.env.get("FIREBASE_PROJECT_ID") ?? "";
    const serviceAccountJson = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "";

    if (!firebaseProjectId || !serviceAccountJson) {
      throw new Error(
        "Missing FIREBASE_PROJECT_ID or FIREBASE_SERVICE_ACCOUNT_JSON environment variable."
      );
    }

    const accessToken = await getFirebaseAccessToken(serviceAccountJson);

    // 4. OPTIMASI JARINGAN (ES6 Promise.allSettled() alih-alih Promise.all())
    const results = await Promise.allSettled(
      uniqueTokens.map((token) =>
        sendFcmNotification(
          firebaseProjectId,
          accessToken,
          token,
          notificationTitle,
          notificationBody,
          eventId,
          notificationType
        )
      )
    );

    let successCount = 0;
    let failureCount = 0;
    const failures: any[] = [];

    // Parse status yang dikembalikan oleh Promise.allSettled()
    results.forEach((res) => {
      if (res.status === "fulfilled") {
        if (res.value.success) {
          successCount++;
        } else {
          failureCount++;
          failures.push({ token: res.value.token, error: res.value.error });
        }
      } else {
        failureCount++;
        failures.push({ error: res.reason });
      }
    });

    if (failures.length > 0) {
      console.error("Some notifications failed:", JSON.stringify(failures));
    }

    console.log(
      `Done. Success: ${successCount}, Failed: ${failureCount}`
    );

    return new Response(
      JSON.stringify({
        message: "Notification dispatch complete",
        type: notificationType,
        totalDevices: uniqueTokens.length,
        successCount,
        failureCount,
        // Uncomment ini jika ingin failures detail di response body 
        // failures: failures,
      }),
      {
        status: 200,
        headers: { "Content-Type": "application/json" },
      }
    );
  } catch (err) {
    const errorMessage = err instanceof Error ? err.message : String(err);
    console.error("Edge Function Error:", errorMessage);
    return new Response(
      JSON.stringify({ error: errorMessage }),
      {
        status: 500,
        headers: { "Content-Type": "application/json" },
      }
    );
  }
});
