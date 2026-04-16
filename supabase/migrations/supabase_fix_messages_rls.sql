-- Allow users to update their own messages (for editing and soft delete)
CREATE POLICY "Users can update their own messages"
ON public.division_messages FOR UPDATE
USING (auth.uid() = user_id);
