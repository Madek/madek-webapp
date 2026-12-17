require 'spec_helper'

describe PersonNamesakes do
  def person(first_name, last_name, pseudonym = nil, subtype = 'Person')
    create(:person, first_name: first_name, last_name: last_name,
                    pseudonym: pseudonym, subtype: subtype)
  end

  def namesakes?(person, entry: create(:media_entry, is_published: false))
    create(:meta_datum_people, media_entry: entry, people: [person])
    described_class.new(entry).include?(person.id)
  end

  it 'does not match a unique name' do
    subject = person('Petra', 'Musterfrau')
    person('Petra', 'Mustermann')
    expect(namesakes?(subject)).to be false
  end

  it 'ignores case, surrounding spaces, pseudonym and subtype' do
    subject = person('Petra', 'Musterfrau', 'Pem')
    person(' petra', 'MUSTERFRAU ', nil, 'PeopleGroup')
    expect(namesakes?(subject)).to be true
  end

  it 'does not match a partial name' do
    subject = person('Petra', 'Musterfrau')
    person(nil, 'Musterfrau')
    expect(namesakes?(subject)).to be false
  end

  it 'compares the pseudonym if it is the only name' do
    subject = person(nil, nil, 'Pem')
    other = person(nil, nil, 'Other')
    person(nil, nil, 'pem')
    person('Petra', 'Musterfrau', 'Other')
    expect(namesakes?(subject)).to be true
    expect(namesakes?(other)).to be false
  end

  context 'person with a namesake' do
    let(:subject_person) { person('Petra', 'Musterfrau') }
    before { person('Petra', 'Musterfrau') }

    it 'does not match people who are not in the entry' do
      entry = create(:media_entry, is_published: false)
      expect(described_class.new(entry).include?(subject_person.id)).to be false
    end

    it 'is empty for a published entry' do
      expect(namesakes?(subject_person, entry: create(:media_entry))).to be false
    end

    it 'is empty for a collection' do
      collection = create(:collection)
      create(:meta_datum_people, media_entry: nil, collection: collection,
                                 people: [subject_person])
      expect(described_class.new(collection).include?(subject_person.id)).to be false
    end
  end
end
