class MessagesController < ApplicationController
  before_action :authenticate_user!

 def create
  target = params[:conversation_id] # π.χ. "1" ή "user_5"

  if target.start_with?("user_")
    # Αν επιλέξαμε φίλο που δεν έχουμε ξαναμιλήσει
    user_id = target.split("_").last
    @conversation = find_or_create_1v1_conversation(current_user.id, user_id)
  else
    # Αν επιλέξαμε έτοιμη ομάδα ή υπάρχον chat
    @conversation = Conversation.find(target)
  end

  @message = @conversation.messages.build(message_params)
  @message.user = current_user

  if @message.save
    redirect_back fallback_location: root_path, notice: "Το μήνυμα στάλθηκε!"
  else
    redirect_back fallback_location: root_path, alert: "Αποτυχία."
  end
end

  private

  def message_params
    params.require(:message).permit(:body)
  end

  # Βοηθητική μέθοδος για να βρίσκει το chat με τη Μαρία
  def find_or_create_1v1_conversation(user1_id, user2_id)
    conv = Conversation.joins(:participations)
                       .where(post_id: nil)
                       .where(participations: { user_id: [user1_id, user2_id] })
                       .group('conversations.id')
                       .having('count(conversations.id) = 2')
                       .first
    
    if conv.nil?
      conv = Conversation.create!
      conv.users << User.find(user1_id)
      conv.users << User.find(user2_id)
    end
    conv
  end
end