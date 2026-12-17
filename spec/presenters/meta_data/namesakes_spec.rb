require 'spec_helper'

describe 'Namesakes in people meta data' do
  let(:user) { create(:user) }
  let(:is_published) { false }
  let(:entry) do
    create(:media_entry, is_published: is_published, creator: user, responsible_user: user)
  end
  let(:namesake) { create(:person, first_name: 'Petra', last_name: 'Musterfrau') }
  let(:unique) { create(:person, first_name: 'Petra', last_name: 'Mustermann') }
  let!(:meta_datum) do
    create(:meta_datum_people, media_entry: entry, people: [namesake, unique])
  end

  before { create(:person, first_name: 'Petra', last_name: 'Musterfrau') }

  def flags(presenter)
    presenter.dump[:values].to_h { |v| [v[:uuid], v[:has_namesakes]] }
  end

  def show_flags(**options)
    presenter = Presenters::MetaData::MetaDataShow.new(entry, user, **options)
    datum = presenter.by_vocabulary.flat_map(&:meta_data)
              .find { |md| md.meta_key_id == meta_datum.meta_key_id }
    flags(datum)
  end

  def edit_flags(presenter)
    flags(presenter.meta_data.meta_datum_by_meta_key_id[meta_datum.meta_key_id])
  end

  let(:marked) { { namesake.id => true, unique.id => nil } }
  let(:unmarked) { { namesake.id => nil, unique.id => nil } }

  context 'unpublished entry' do
    it 'flags in show view' do
      expect(show_flags(namesakes: PersonNamesakes.new(entry))).to eq marked
    end

    it 'flags in edit form' do
      presenter = Presenters::MetaData::EditContextMetaData.new(entry, user, nil, true)
      expect(edit_flags(presenter)).to eq marked
    end

    it 'queries namesakes only once per entry' do
      context = create(:context)
      create(:context_key, context: context, meta_key: meta_datum.meta_key)
      AppSetting.first.update!(context_for_entry_summary: context.id,
                               contexts_for_entry_extra: [context.id])
      count = 0
      counter = lambda do |*, payload|
        count += 1 if payload[:sql].include?('people AS others')
      end
      ActiveSupport::Notifications.subscribed(counter, 'sql.active_record') do
        Presenters::MetaData::MetaDataShow
          .new(entry, user, namesakes: PersonNamesakes.new(entry)).dump
      end
      expect(count).to eq 1
    end

    it 'does not flag by default' do
      expect(show_flags).to eq unmarked
    end

    it 'does not flag in batch edit' do
      presenter = Presenters::Shared::MediaResource::BatchMediaResourceEdit.new(entry, user)
      expect(edit_flags(presenter)).to eq unmarked
    end

    it 'flags people with roles' do
      with_roles = create(:meta_datum_people_with_roles, media_entry: entry,
                          people_with_roles: [{ person: namesake, role: nil },
                                              { person: unique, role: nil }])
      presenter = Presenters::MetaData::MetaDatumCommon.new(
        with_roles, user, namesakes: PersonNamesakes.new(entry))
      expect(flags(presenter)).to eq marked
    end
  end

  context 'published entry' do
    let(:is_published) { true }

    it 'does not flag' do
      expect(show_flags(namesakes: PersonNamesakes.new(entry))).to eq unmarked
    end
  end
end
