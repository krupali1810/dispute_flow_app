class DisputesController < ApplicationController
  before_action :require_any_access!
  before_action :set_dispute, only: [ :show, :update, :add_evidence ]
  before_action :require_reviewer_or_admin!, only: [ :update, :add_evidence ]

  def index
    @disputes = Dispute.includes(:charge, :case_actions, :evidence)
                       .recent
                       .limit(50)

    @disputes = @disputes.where(status: params[:status]) if params[:status].present?
  end

  def show
    @evidence = @dispute.evidence.recent
    @case_actions = @dispute.case_actions.recent.limit(20)
  end

  def update
    old_status = @dispute.status

    # Skip the automatic callback to avoid duplicate case actions
    @dispute.define_singleton_method(:log_status_change) { }

    # Set closed_at if status is changing to won or lost
    update_params = dispute_params
    if [ "won", "lost" ].include?(update_params[:status]) && !@dispute.closed?
      update_params[:closed_at] = Time.current
    end

    if @dispute.update(update_params)
      # Log the manual status change
      case_action = @dispute.case_actions.build(
        user: current_user,
        actor: current_user.email,
        action: "manual_status_change",
        note: params[:note].present? ? params[:note] : nil,
        created_at: Time.current,
        details: {
          previous_status: old_status,
          new_status: @dispute.status,
          reason: params[:reason].present? ? params[:reason] : nil
        }
      )

      unless case_action.save
        puts "Failed to create case action: #{case_action.errors.full_messages.join(', ')}"
      end

      redirect_to @dispute, notice: "Dispute updated successfully."
    else
      @evidence = @dispute.evidence.recent
      @case_actions = @dispute.case_actions.recent.limit(20)
      render :show, status: :unprocessable_entity
    end
  end

  def add_evidence
    @evidence = @dispute.evidence.build(evidence_params)
    @evidence.user = current_user

    # Process file upload if present
    if params[:evidence][:file].present?
      uploaded_file = params[:evidence][:file]
      @evidence.file_name = uploaded_file.original_filename
      @evidence.file_content_type = uploaded_file.content_type
      @evidence.file_size = uploaded_file.size
    end

    if @evidence.save
      case_action = @dispute.case_actions.build(
        user: current_user,
        actor: current_user.email,
        action: "evidence_added",
        note: "Added #{@evidence.kind}" + (@evidence.description.present? ? ": #{@evidence.description}" : ""),
        created_at: Time.current,
        details: { evidence_id: @evidence.id }
      )

      unless case_action.save
        Rails.logger.error "Failed to create case action: #{case_action.errors.full_messages.join(', ')}"
      end

      redirect_to @dispute, notice: "Evidence added successfully."
    else
      @evidence = @dispute.evidence.recent
      @case_actions = @dispute.case_actions.recent.limit(20)
      render :show, status: :unprocessable_entity
    end
  end

  private

  def set_dispute
    @dispute = Dispute.find(params[:id])
  end

  def dispute_params
    params.require(:dispute).permit(:status, :closed_at)
  end

  def evidence_params
    params.require(:evidence).permit(
      :kind, :content, :description, :file_name, :file_path, :file
    )
  end
end
