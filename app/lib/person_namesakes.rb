# People of an unpublished media entry sharing first and last name with another person.
# The pseudonym only counts if there is neither a first nor a last name.
# Empty for published entries and collections. Queries lazily and only once.
class PersonNamesakes
  NAME_KEY = lambda do |table|
    first, last, pseudonym = %w[first_name last_name pseudonym].map do |column|
      "lower(btrim(coalesce(#{table}.#{column}, '')))"
    end
    "(#{first}, #{last}, CASE WHEN #{first} = '' AND #{last} = '' THEN #{pseudonym} ELSE '' END)"
  end

  def initialize(media_resource)
    @media_resource = media_resource
  end

  def include?(person_id)
    ids.include?(person_id)
  end

  private

  def ids
    @ids ||= unpublished_entry? ? fetch_ids : Set.new
  end

  def unpublished_entry?
    @media_resource.is_a?(MediaEntry) && !@media_resource.is_published
  end

  def fetch_ids
    Person
      .unscoped
      .where(id: person_ids)
      .where(<<~SQL)
        EXISTS (
          SELECT 1 FROM people AS others
          WHERE others.id <> people.id
          AND #{NAME_KEY.call('others')} = #{NAME_KEY.call('people')}
        )
      SQL
      .pluck(:id)
      .to_set
  end

  def person_ids
    MetaDatum::Person
      .where(meta_datum_id: MetaDatum.where(media_entry_id: @media_resource.id).select(:id))
      .select(:person_id)
  end
end
