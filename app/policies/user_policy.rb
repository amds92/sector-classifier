# frozen_string_literal: true

class UserPolicy < ApplicationPolicy
  # List users
  def index?
    user.admin? || user.manager?
  end

  # View user details
  def show?
    user.admin? || user.manager? || record.id == user.id
  end

  # Create new user (only admins)
  def create?
    user.admin?
  end

  # Update user
  def update?
    # Admins can update anyone
    return true if user.admin?
    
    # Managers can update viewers
    return true if user.manager? && record.viewer?
    
    # Users can update their own profile (limited fields)
    record.id == user.id
  end

  # Delete user (only admins, can't delete self)
  def destroy?
    user.admin? && record.id != user.id
  end

  # Activate/deactivate user
  def toggle_active?
    user.admin? && record.id != user.id
  end

  # Change user role (only admins)
  def change_role?
    user.admin? && record.id != user.id
  end

  # Reset password (admins or self)
  def reset_password?
    user.admin? || record.id == user.id
  end

  # Manage 2FA (only self)
  def manage_two_factor?
    record.id == user.id
  end

  # Regenerate API token (only self or admin)
  def regenerate_api_token?
    user.admin? || record.id == user.id
  end

  # Permitted attributes for creation
  def permitted_attributes_for_create
    if user.admin?
      [:email, :name, :password, :password_confirmation, :role, :active]
    else
      []
    end
  end

  # Permitted attributes for update
  def permitted_attributes_for_update
    if user.admin?
      # Admins can update everything except their own role
      attrs = [:email, :name, :password, :password_confirmation, :active]
      attrs << :role unless record.id == user.id
      attrs
    elsif user.manager? && record.viewer?
      # Managers can update limited fields of viewers
      [:name, :active]
    elsif record.id == user.id
      # Users can update their own info
      [:name, :password, :password_confirmation]
    else
      []
    end
  end

  class Scope < Scope
    def resolve
      if user.admin?
        # Admins see all users
        scope.all
      elsif user.manager?
        # Managers see themselves and viewers
        scope.where('role = ? OR id = ?', 'viewer', user.id)
      else
        # Viewers see only themselves
        scope.where(id: user.id)
      end
    end
  end
end
