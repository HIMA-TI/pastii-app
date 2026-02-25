-- Add editing and soft delete to messages
ALTER TABLE public.division_messages 
ADD COLUMN IF NOT EXISTS is_deleted boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS edited_at timestamp with time zone;

-- Create table to track who read the chat (Last Read cursor)
CREATE TABLE IF NOT EXISTS public.division_chat_reads (
    user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    division_id bigint NOT NULL REFERENCES public.divisions(id) ON DELETE CASCADE,
    last_read_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
    PRIMARY KEY (user_id, division_id)
);

-- Enable RLS
ALTER TABLE public.division_chat_reads ENABLE ROW LEVEL SECURITY;

-- Policies
-- 1. View: Members can see who read messages in their division
CREATE POLICY "Users can view read receipts for their division"
ON public.division_chat_reads FOR SELECT
USING (
    division_id IN (
        SELECT division_id FROM public.profiles
        WHERE profiles.id = auth.uid()
    )
);

-- 2. Insert/Update: Users can update their own read status
CREATE POLICY "Users can upsert their own read receipt"
ON public.division_chat_reads FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own read receipt"
ON public.division_chat_reads FOR UPDATE
USING (auth.uid() = user_id);
