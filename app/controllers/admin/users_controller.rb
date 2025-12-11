# frozen_string_literal: true

module Admin
  class UsersController < Admin::BaseController
    before_action :set_user, only: [:show, :edit, :update, :destroy, :toggle_active, :regenerate_api_token]
    after_action :verify_authorized
    
    skip_before_action :ensure_admin! # Pundit policies will handle authorization

    # GET /admin/users
    def index
      authorize User
      @users = policy_scope(User).order(created_at: :desc)
      
      respond_to do |format|
        format.html
        format.json do
          render json: {
            users: @users.as_json(
              only: [:id, :email, :name, :role, :active, :otp_required_for_login, :created_at],
              methods: [:two_factor_enabled?],
              include: {
                created_by: { only: [:id, :name, :email] }
              }
            )
          }
        end
      end
    end

    # GET /admin/users/new
    def new
      @user = User.new
      authorize @user
    end

    # GET /admin/users/:id
    def show
      authorize @user
      
      respond_to do |format|
        format.html
        format.json do
          render json: {
            user: @user.as_json(
              only: [:id, :email, :name, :role, :active, :otp_required_for_login, 
                     :sign_in_count, :current_sign_in_at, :last_sign_in_at,
                     :api_token_created_at, :created_at, :updated_at],
              methods: [:two_factor_enabled?, :api_token_valid?],
              include: {
                created_by: { only: [:id, :name, :email] },
                updated_by: { only: [:id, :name, :email] }
              }
            ),
            api_token: current_user.admin? || @user.id == current_user.id ? @user.api_token : nil
          }
        end
      end
    end

    # GET /admin/users/:id/edit
    def edit
      authorize @user
    end

    # POST /admin/users
    def create
      @user = User.new(user_params)
      authorize @user
      
      @user.created_by = current_user
      @user.updated_by = current_user
      @user.skip_confirmation! if params[:user][:skip_confirmation] == '1'

      if @user.save
        respond_to do |format|
          format.html do
            flash[:notice] = 'User created successfully'
            redirect_to admin_user_path(@user)
          end
          format.json do
            render json: {
              message: 'User created successfully',
              user: @user.as_json(only: [:id, :email, :name, :role, :active]),
              api_token: @user.api_token
            }, status: :created
          end
        end
      else
        respond_to do |format|
          format.html { render :new, status: :unprocessable_entity }
          format.json do
            render json: { errors: @user.errors.full_messages }, status: :unprocessable_entity
          end
        end
      end
    end

    # PATCH/PUT /admin/users/:id
    def update
      authorize @user
      
      @user.updated_by = current_user
      
      if @user.update(user_params)
        respond_to do |format|
          format.html do
            flash[:notice] = 'User updated successfully'
            redirect_to admin_user_path(@user)
          end
          format.json do
            render json: {
              message: 'User updated successfully',
              user: @user.as_json(only: [:id, :email, :name, :role, :active])
            }
          end
        end
      else
        respond_to do |format|
          format.html { render :edit, status: :unprocessable_entity }
          format.json do
            render json: { errors: @user.errors.full_messages }, status: :unprocessable_entity
          end
        end
      end
    end

    # DELETE /admin/users/:id
    def destroy
      authorize @user
      
      if @user.deactivate!
        render json: {
          message: 'User deactivated successfully'
        }
      else
        render json: {
          errors: ['Failed to deactivate user']
        }, status: :unprocessable_entity
      end
    end

    # POST /admin/users/:id/toggle_active
    def toggle_active
      authorize @user, :toggle_active?
      
      if @user.active?
        @user.deactivate!
        message = 'User deactivated'
      else
        @user.activate!
        message = 'User activated'
      end

      render json: {
        message: message,
        user: @user.as_json(only: [:id, :active])
      }
    end

    # POST /admin/users/:id/regenerate_api_token
    def regenerate_api_token
      authorize @user, :regenerate_api_token?
      
      @user.regenerate_api_token!
      
      render json: {
        message: 'API token regenerated successfully',
        api_token: @user.api_token,
        api_token_created_at: @user.api_token_created_at
      }
    end

    private

    def set_user
      @user = User.find(params[:id])
    end

    def user_params
      if @user&.persisted?
        # Update existing user
        params.require(:user).permit(policy(@user).permitted_attributes_for_update)
      else
        # Create new user
        params.require(:user).permit(policy(User).permitted_attributes_for_create)
      end
    end
  end
end
