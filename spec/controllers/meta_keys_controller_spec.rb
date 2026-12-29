require 'spec_helper'

# The search for meta keys takes its term as text, whatever characters it
# holds; see the datalayer (spec/models/meta_key/filter_by_term_spec.rb).
describe MetaKeysController do
  let(:user) { FactoryBot.create :user }

  before :each do
    FactoryBot.create(:meta_key_text,
                      id: 'test:plain',
                      labels: { de: 'Zebrastreifen' })
    FactoryBot.create(:meta_key_text,
                      id: 'test:marks',
                      labels: { de: "50%s Rabatt? It's so" })
  end

  def search(term)
    get(:index,
        params: { search_term: term, format: :json },
        session: { user_id: user.id })
    assert_response 200
    JSON.parse(response.body).map { |meta_key| meta_key['uuid'] }
  end

  it 'finds a key by a word of its label' do
    expect(search('Zebrastreifen')).to eq ['test:plain']
    expect(search('Rabatt')).to eq ['test:marks']
  end

  ['Rabatt?', '?Rabatt', '50%', '50%s Rabatt?', "Rabatt? It's"].each do |term|
    it "takes the term #{term.inspect} as text" do
      expect(search(term)).to eq ['test:marks']
    end
  end

  it 'is not available without sign-in' do
    expect { get :index, params: { search_term: 'Rabatt', format: :json } }
      .to raise_error Errors::UnauthorizedError
  end
end
