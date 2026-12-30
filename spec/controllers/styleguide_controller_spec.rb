require 'spec_helper'

# The style guide is a public page. Some of its examples show real records;
# those take publicly viewable records only, whoever looks at the page.
#
# These are request specs on purpose: the pages have to be rendered, and
# controller specs render views only on demand.
describe 'Style guide', type: :request do
  let(:owner) { create(:user) }

  before(:each) do
    AppSetting.first || create(:app_setting)
    @public_entry = create(:media_entry_with_title,
                           title: 'Eintrag fuer alle',
                           responsible_user: owner,
                           get_metadata_and_previews: true)
    @public_set = create(:collection_with_title,
                         title: 'Set fuer alle',
                         responsible_user: owner,
                         get_metadata_and_previews: true)
    # created last, so they come first in the default order of the lists
    @hidden_entry = create(:media_entry_with_title,
                           title: 'Eintrag nicht fuer alle',
                           responsible_user: owner,
                           get_metadata_and_previews: false)
    @hidden_set = create(:collection_with_title,
                         title: 'Set nicht fuer alle',
                         responsible_user: owner,
                         get_metadata_and_previews: false)
  end

  def ids_in_page
    response.body.scan(/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/).uniq
  end

  def expect_rendered_examples
    assert_response :success
    expect(response.body.scan('data-react-props').size).to be > 0
  end

  def expect_no_hidden_records
    expect(ids_in_page).not_to include @hidden_entry.id
    expect(ids_in_page).not_to include @hidden_set.id
    expect(response.body).not_to include 'nicht fuer alle'
  end

  it 'shows publicly viewable records in the examples of the React section' do
    get styleguide_section_path('React')
    expect_rendered_examples
    expect(ids_in_page).to include @public_entry.id
    expect(ids_in_page).to include @public_set.id
    expect_no_hidden_records
  end

  it 'does so on every page of the list in the examples' do
    get styleguide_section_path('React', list: { page: 1, per_page: 1 })
    expect_rendered_examples
    expect(ids_in_page).to include @public_entry.id
    expect_no_hidden_records
    [2, 3].each do |page|
      get styleguide_section_path('React', list: { page: page, per_page: 1 })
      expect_rendered_examples
      expect_no_hidden_records
    end
  end

  it 'does so for a signed-in person who may see more' do
    allow_any_instance_of(ApplicationController)
      .to receive(:current_user).and_return(owner)
    get styleguide_section_path('React')
    expect_rendered_examples
    expect(ids_in_page).to include @public_entry.id
    expect_no_hidden_records
  end

  it 'does so for the single example pages' do
    get styleguide_element_path('React', 'resource_thumbnail')
    expect_rendered_examples
    expect(ids_in_page).to include @public_entry.id
    expect(ids_in_page).to include @public_set.id
    expect_no_hidden_records

    get styleguide_element_path('React', 'media_resources_box')
    expect_rendered_examples
    expect(ids_in_page).to include @public_entry.id
    expect_no_hidden_records
  end

  it 'renders the section when there is no publicly viewable record' do
    MediaEntry.unscoped.update_all(get_metadata_and_previews: false)
    Collection.unscoped.update_all(get_metadata_and_previews: false)
    get styleguide_section_path('React')
    expect_rendered_examples
    expect(ids_in_page).not_to include @public_entry.id
    expect(ids_in_page).not_to include @public_set.id
    expect_no_hidden_records
  end
end
