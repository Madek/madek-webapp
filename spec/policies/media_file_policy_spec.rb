require 'spec_helper'

# Who gets the original file of a media entry: everybody if the entry says
# so, otherwise the people who are responsible for the entry and the people
# it is entrusted to. A request without sign-in is nobody of them.
describe MediaFilePolicy do
  let(:owner) { FactoryBot.create :user }
  let(:member) { FactoryBot.create :user }
  let(:somebody) { FactoryBot.create :user }
  let(:delegation) do
    delegation = FactoryBot.create :delegation
    delegation.users << member
    delegation
  end

  def allowed?(user, entry)
    MediaFilePolicy.new(user, entry.media_file).show?
  end

  context 'entry of a person, previews public, original not' do
    let(:entry) do
      FactoryBot.create :media_entry_with_image_media_file,
                        responsible_user: owner,
                        get_metadata_and_previews: true,
                        get_full_size: false
    end

    it 'allows the responsible person' do
      expect(allowed?(owner, entry)).to be true
    end

    it 'refuses another person' do
      expect(allowed?(somebody, entry)).to be_falsey
    end

    it 'refuses a request without sign-in' do
      expect(allowed?(nil, entry)).to be_falsey
    end

    it 'allows a person the original is entrusted to' do
      FactoryBot.create :media_entry_user_permission,
                        media_entry: entry, user: somebody,
                        get_metadata_and_previews: true, get_full_size: true
      expect(allowed?(somebody, entry)).to be true
    end
  end

  context 'entry of a delegation, previews public, original not' do
    let(:entry) do
      FactoryBot.create :media_entry_with_image_media_file,
                        responsible_user: nil,
                        responsible_delegation: delegation,
                        get_metadata_and_previews: true,
                        get_full_size: false
    end

    it 'allows a member of the delegation' do
      expect(allowed?(member, entry)).to be true
    end

    it 'refuses another person' do
      expect(allowed?(somebody, entry)).to be_falsey
    end

    it 'refuses a request without sign-in' do
      expect(allowed?(nil, entry)).to be_falsey
    end
  end

  context 'entry with a public original' do
    it 'allows a request without sign-in, whoever is responsible' do
      [{ responsible_user: owner },
       { responsible_user: nil, responsible_delegation: delegation }].each do |responsible|
        entry = FactoryBot.create :media_entry_with_image_media_file,
                                  get_metadata_and_previews: true,
                                  get_full_size: true,
                                  **responsible
        expect(allowed?(nil, entry)).to be true
      end
    end
  end
end

describe 'Request for the original of a media file', type: :request do
  it 'is answered with 401 for an entry of a delegation without sign-in' do
    entry = FactoryBot.create :media_entry_with_image_media_file,
                              responsible_user: nil,
                              responsible_delegation: FactoryBot.create(:delegation),
                              get_metadata_and_previews: true,
                              get_full_size: false
    get media_file_path(entry.media_file)
    assert_response 401
  end
end
