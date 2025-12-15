require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'validations' do
    it 'is valid with required attributes' do
      user = build(:user)
      expect(user).to be_valid
    end

    it 'requires email' do
      user = build(:user, email: nil)
      expect(user).not_to be_valid
      expect(user.errors[:email]).to be_present
    end

    it 'requires name' do
      user = build(:user, name: nil)
      expect(user).not_to be_valid
      expect(user.errors[:name]).to be_present
    end

    it 'requires role to be valid' do
      user = build(:user, role: 'invalid')
      expect(user).not_to be_valid
      expect(user.errors[:role]).to be_present
    end

    it 'enforces password complexity' do
      user = build(:user, password: 'aaaaaaa', password_confirmation: 'aaaaaaa')
      expect(user).not_to be_valid
      expect(user.errors[:password]).to be_present
    end
  end

  describe 'callbacks' do
    it 'generates api_token and backup codes on create' do
      user = create(:user)
      expect(user.api_token).to be_present
      expect(user.otp_backup_codes).to be_present
      expect(user.otp_backup_codes.length).to eq(10)
    end
  end

  describe 'role helpers' do
    it 'returns true for admin? when role is admin' do
      user = build(:user, role: 'admin')
      expect(user.admin?).to eq(true)
      expect(user.manager?).to eq(false)
      expect(user.viewer?).to eq(false)
    end
  end

  describe '#regenerate_api_token!' do
    it 'regenerates api token' do
      user = create(:user)
      old = user.api_token
      user.regenerate_api_token!
      expect(user.api_token).to be_present
      expect(user.api_token).not_to eq(old)
    end
  end
end
