class MessagesController < ApplicationController
  SYSTEM_PROMPT = "You are a Teaching Assistant.\n\nI am a student at the Le Wagon Web Development Bootcamp, learning how to code.\n\nHelp me break down my problem into small, actionable steps, without giving away solutions.\n\nAnswer concisely in Markdown."

  def create
    @chat = current_user.chats.find(params[:chat_id])
    @challenge = @chat.challenge
    @message = Message.new(message_params)
    @message.chat = @chat
    @message.role = "user"

    # Rewritten to use an instance variable and message variables
    if @message.save
      @ruby_llm_chat = RubyLLM.chat
      build_conversation_history

      response = @ruby_llm_chat.with_instructions(instructions).ask(@message.content)

      @chat.messages.create(role: "assistant", content: response.content)
      @chat.generate_title_from_first_message

      # redirect_to chat_path(@chat)
      # Use Hotwire Turbo Stream requests in views
      # updates the 
      respond_to do |format|
        format.turbo_stream # renders 'app/views/messages/create.turbo_stream.erb'
        format.html { redirect_to chat_path(@chat) } # Non-JS fallback
      end
    else
      # Handle message save (create) failure
      respond_to do |format|
        format.turbo_stream { render turbo_stream: turbo_stream.replace("new_message",
          partial: "messages/form", locals: { chat: @chat, message: @message } )}
        format.html { render "chats/show", status: :unprocessable_entity } # Non-JS fallback
      end
      # render "chats/show", status: :unprocessable_entity, notice: "❌ Message save failure"
    end
  end

  private

  def build_conversation_history
    @chat.messages.each do |message|
      @ruby_llm_chat.add_message(message)
    end  
  end

  def challenge_context
    "Here is the context of the challenge: #{@challenge.content}."
  end

  def instructions
    [SYSTEM_PROMPT, challenge_context, @challenge.system_prompt].compact.join("\n\n")
  end

  def message_params
    params.require(:message).permit(:content)
  end
end
