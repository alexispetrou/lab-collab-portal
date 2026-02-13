class MessagesController < ApplicationController
  before_action :authenticate_user!

  def create
    target = params[:conversation_id] # π.χ. "1" ή "user_5"

    if target.blank?
      return redirect_back fallback_location: root_path, alert: "Παρακαλώ επιλέξτε παραλήπτη."
    end

    if target.start_with?("user_")
      # Αν επιλέξαμε φίλο που δεν έχουμε ξαναμιλήσει (π.χ. "user_5")
      user_id = target.split("_").last
      @conversation = find_or_create_1v1_conversation(current_user.id, user_id)
    else
      # Αν επιλέξαμε έτοιμη ομάδα ή υπάρχον chat (π.χ. "1")
      @conversation = Conversation.find(target)
    end

    @message = @conversation.messages.build(message_params)
    @message.user = current_user

    if @message.save
      # === ΔΗΜΙΟΥΡΓΙΑ NOTIFICATION ===
      # Βρίσκουμε όλους τους άλλους χρήστες της συνομιλίας εκτός από τον εαυτό μας
      @conversation.users.where.not(id: current_user.id).each do |recipient|
        Notification.create(
          user: recipient,
          content: "Νέο μήνυμα από #{current_user.name.presence || current_user.email.split('@').first}: #{@message.body.truncate(30)}",
          read: false
        )
      end
      # ==============================

      redirect_back fallback_location: root_path, notice: "Το μήνυμα στάλθηκε!"
    else
      redirect_back fallback_location: root_path, alert: "Αποτυχία αποστολής μηνύματος."
    end
  end

  private

  def message_params
    params.require(:message).permit(:body)
  end

  # Βοηθητική μέθοδος για να βρίσκει ή να δημιουργεί chat 1-προς-1
  def find_or_create_1v1_conversation(user1_id, user2_id)
    # Αναζήτηση συνομιλίας που δεν ανήκει σε Post και έχει ακριβώς αυτούς τους 2 χρήστες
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