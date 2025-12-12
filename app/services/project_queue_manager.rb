class ProjectQueueManager
  MAX_QUEUE_SIZE = 10
  
  def initialize
    @logger = Rails.logger
  end
  
  # Check if project can accept a new request immediately
  def can_accept_request?(project)
    project.reload # Ensure fresh data
    project.active_jobs_count < 1
  end
  
  # Queue size for project
  def queue_size(project)
    project.classification_requests
           .where(job_status: 'queued')
           .count
  end
  
  # Check if queue is full
  def queue_full?(project)
    queue_size(project) >= project.max_queue_size
  end
  
  # Enqueue a new request or process immediately
  def enqueue_or_process(request)
    project = request.project
    
    if queue_full?(project)
      @logger.warn "=== ProjectQueueManager: Queue full for project #{project.id}"
      request.update!(
        job_status: 'rejected',
        completed_at: Time.current,
        meta_data: { error: 'Queue full', max_queue_size: project.max_queue_size }
      )
      return { status: :rejected, reason: 'queue_full' }
    end
    
    if can_accept_request?(project)
      process_immediately(request)
      { status: :processing }
    else
      add_to_queue(request)
      { status: :queued, position: queue_size(project) }
    end
  end
  
  # Process request immediately
  def process_immediately(request)
    project = request.project
    
    ActiveRecord::Base.transaction do
      # Increment active jobs counter
      project.increment!(:active_jobs_count)
      
      # Update request status
      request.update!(job_status: 'queued')
      
      @logger.info "=== ProjectQueueManager: Processing request #{request.id} for project #{project.id}"
    end
    
    # Enqueue Sidekiq job
    ClassificationJob.perform_async(request.id)
  end
  
  # Add request to queue
  def add_to_queue(request)
    request.update!(
      job_status: 'queued',
      created_at: Time.current
    )
    
    @logger.info "=== ProjectQueueManager: Queued request #{request.id} for project #{request.project_id}"
  end
  
  # Release slot and process next request in queue
  def release_slot_and_process_next(project)
    ActiveRecord::Base.transaction do
      # Decrement counter
      project.decrement!(:active_jobs_count)
      
      # Ensure it doesn't go negative
      if project.active_jobs_count < 0
        project.update!(active_jobs_count: 0)
      end
      
      @logger.info "=== ProjectQueueManager: Released slot for project #{project.id}"
    end
    
    # Process next in queue if available
    process_next_in_queue(project)
  end
  
  # Process next request in queue for this project
  def process_next_in_queue(project)
    return unless can_accept_request?(project)
    
    next_request = project.classification_requests
                          .where(job_status: 'queued')
                          .where('started_at IS NULL') # Not yet started
                          .order(:created_at)
                          .first
    
    if next_request
      @logger.info "=== ProjectQueueManager: Processing next in queue: request #{next_request.id}"
      process_immediately(next_request)
    else
      @logger.info "=== ProjectQueueManager: No more requests in queue for project #{project.id}"
    end
  end
  
  # Get queue statistics for a project
  def queue_stats(project)
    {
      active_jobs: project.active_jobs_count,
      queued_jobs: queue_size(project),
      max_queue_size: project.max_queue_size,
      can_accept: can_accept_request?(project),
      queue_full: queue_full?(project)
    }
  end
end
