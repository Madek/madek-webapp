require 'spec_helper'
require 'spec_helper_feature'
require 'spec_helper_feature_shared'

feature 'Resource: MediaEntry' do
  describe 'People sharing their name with others' do
    given(:user) { create(:user, password: 'password') }
    given(:is_published) { false }
    given(:entry) do
      create(:media_entry_with_title,
             is_published: is_published, creator: user, responsible_user: user)
    end
    given(:namesake) { create_person('Petra', 'Musterfrau') }
    given(:unique) { create_person('Petra', 'Mustermann') }
    given(:context) { create(:context) }
    given(:role) { meta_key_with_roles.roles_list.roles.first }
    given(:meta_key_with_roles) { create(:meta_key_people_with_roles) }
    given(:hint) { I18n.t(:meta_data_person_has_namesakes) }

    background do
      create_person('petra', 'Musterfrau')
      create(:media_file_for_image, media_entry: entry)
      people = create(:meta_datum_people, media_entry: entry, people: [namesake, unique])
      create(:meta_datum_people_with_roles,
             media_entry: entry,
             meta_key: meta_key_with_roles,
             people_with_roles: [{ person: namesake, role: role },
                                 { person: unique, role: nil }])
      [people.meta_key, meta_key_with_roles].each do |meta_key|
        create(:context_key, context: context, meta_key: meta_key)
      end
      AppSetting.first.update!(context_for_entry_summary: context.id,
                               contexts_for_entry_edit: [context.id])

      sign_in_as user.login, 'password'
    end

    context 'unpublished entry' do
      scenario 'are marked on the detail page' do
        visit media_entry_path(entry)

        # one field without and one with roles
        expect(page).to have_css('.ui-tag-button', text: 'Petra Mustermann', count: 2)
        expect(marked).to eq ['Petra Musterfrau', 'Petra Musterfrau']
        expect_hint_on_hover(all('.has-namesakes'))
      end

      scenario 'are marked in the edit form' do
        visit edit_meta_data_by_context_media_entry_path(entry, context.id)

        expect(page).to have_css('.multi-select-tag', text: 'Petra Mustermann')
        expect(page).to have_css('td', text: 'Petra Mustermann')
        expect(marked).to eq ['Petra Musterfrau', "Petra Musterfrau: #{role.label}"]
        expect_hint_on_hover(all('.has-namesakes'))
      end
    end

    context 'published entry' do
      given(:is_published) { true }

      scenario 'are not marked on the detail page' do
        visit media_entry_path(entry)

        expect(page).to have_css('.ui-tag-button', text: 'Petra Musterfrau', count: 2)
        expect(page).to have_no_css('.has-namesakes')
      end

      scenario 'are not marked in the edit form' do
        visit edit_meta_data_by_context_media_entry_path(entry, context.id)

        expect(page).to have_css('.multi-select-tag', text: 'Petra Musterfrau')
        expect(page).to have_no_css('.has-namesakes')
      end
    end

    def create_person(first_name, last_name)
      create(:person, first_name: first_name, last_name: last_name, pseudonym: nil)
    end

    def marked
      all('.has-namesakes', minimum: 1).map(&:text)
    end

    def expect_hint_on_hover(elements)
      elements.each do |element|
        # in the edit form only the name triggers the tooltip
        (element.first('span', minimum: 0) || element).hover
        expect(page).to have_css('.tooltip', text: hint, count: 1)
        find('h1', match: :first).hover
        expect(page).to have_no_css('.tooltip')
      end
    end
  end
end
