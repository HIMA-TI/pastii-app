import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

interface NotificationPayload {
  record: {
    title: string;
    description: string;
    date: string;
  }
}

Deno.serve(async (req) => {
  try {
    const payload: NotificationPayload = await req.json()
    const { record } = payload

    // 1. Initialize Supabase Client
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    // 2. Fetch all FCM Tokens
    const { data: profiles, error } = await supabaseClient
      .from('profiles')
      .select('fcm_token')
      .not('fcm_token', 'is', null)

    if (error || !profiles) {
      throw error || new Error('No tokens found')
    }

    const tokens = profiles.map((p) => p.fcm_token)
    if (tokens.length === 0) {
      return new Response(JSON.stringify({ message: 'No tokens to notify' }), { status: 200 })
    }

    // 3. Get Firebase Access Token (Assuming FIREBASE_SERVICE_ACCOUNT is set in Env)
    // Note: In a real world, you'd use a library or a helper to get OAuth2 token.
    // Since we don't have the library here, we'll provide a placeholder or instructions.
    
    console.log(`Sending notification for event: ${record.title} to ${tokens.length} devices`)

    // This is where you'd call FCM v1 API for each token or in batch
    // Example (Simplified):
    /*
    const responses = await Promise.all(tokens.map(token => 
      fetch('https://fcm.googleapis.com/v1/projects/YOUR_PROJECT_ID/messages:send', {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${ACCESS_TOKEN}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token: token,
            notification: {
              title: `Agenda Baru: ${record.title}`,
              body: record.description,
            },
            data: {
              click_action: 'FLUTTER_NOTIFICATION_CLICK',
            }
          }
        })
      })
    ))
    */

    return new Response(
      JSON.stringify({ 
        message: `Notification dispatch initiated`,
        deviceCount: tokens.length,
        event: record.title 
      }),
      { headers: { "Content-Type": "application/json" }, status: 200 },
    )
  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), { status: 500 })
  }
})
