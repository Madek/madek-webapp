module Modules
  module MetaDataImport
    extend ActiveSupport::Concern
    include Modules::SharedUpdate

    private

    # Stores the values mapped by `IoMapping`; a failing key is skipped without
    # affecting the others. Returns the imported, the partly imported and the
    # failed meta keys.
    def store_io_mapped_meta_data!(media_entry, data, overwrite:)
      imported = []
      partial = []
      failed = []

      io_mapped_values(data).each do |meta_key, value|
        next if !overwrite && media_entry.meta_data.find_by_meta_key_id(meta_key.id)

        checked_value, complete = checked_meta_datum_value(meta_key, value)
        in_savepoint_with_immediate_constraints do
          handle_meta_datum_in_case_of_single_update!(media_entry, meta_key.id, checked_value)
        end
        (complete ? imported : partial) << meta_key
      rescue => e
        Rails.logger.info "Metadata import: #{meta_key.id}: #{e.message}"
        failed << meta_key
      end

      [imported, partial, failed]
    end

    # Checks deferred constraints within a savepoint instead of at commit,
    # so a violation only rolls back the block.
    def in_savepoint_with_immediate_constraints
      ActiveRecord::Base.transaction(requires_new: true) do
        yield
        ActiveRecord::Base.connection.execute('SET CONSTRAINTS ALL IMMEDIATE')
      end
    ensure
      ActiveRecord::Base.connection.execute('SET CONSTRAINTS ALL DEFERRED')
    end

    # `key_map` may hold several comma-separated keys, the first present one wins.
    # Several mappings of one meta key: the first by `position` wins.
    def io_mapped_values(data)
      IoMapping
        .includes(:meta_key)
        .reorder(:io_interface_id, :position, :id)
        .each_with_object({}) do |mapping, result|
          next if result.key?(mapping.meta_key)

          value = mapping.key_map.to_s.split(',').map(&:strip)
                    .map { |key| data[key] }.find(&:present?)
          result[mapping.meta_key] = value if value.present?
        end
    end

    UUID_PATTERN = /\h{8}-\h{4}-\h{4}-\h{4}-\h{12}/

    # Returns the value to store and whether it holds all of `value`.
    def checked_meta_datum_value(meta_key, value)
      case meta_key.meta_datum_object_type
      when 'MetaDatum::People' then known_uuids(value, ::Person.all)
      when 'MetaDatum::Keywords' then known_uuids(value, ::Keyword.where(meta_key: meta_key))
      when 'MetaDatum::Text', 'MetaDatum::TextDate' then [joined(value), true]
      else [extract_related_uuids(joined(value)), true]
      end
    end

    def joined(value)
      Array(value).map(&:to_s).join(', ')
    end

    # Takes every UUID in a value or list of values, e.g. `Muster, Max <UUID>`,
    # and keeps those found in `scope`; any other text is ignored.
    # Incomplete if a UUID is unknown or a list entry holds none.
    def known_uuids(value, scope)
      entries = Array(value).map(&:to_s).reject(&:blank?)
      uuids = entries.flat_map { |entry| entry.scan(UUID_PATTERN) }.map(&:downcase).uniq
      raise "no UUID found in #{value.inspect}" if uuids.empty?

      known = uuids & scope.where(id: uuids).pluck(:id)
      raise "no known UUID in #{value.inspect}" if known.empty?

      complete = known.size == uuids.size && entries.all? { |entry| entry.match?(UUID_PATTERN) }
      [known, complete]
    end

    def extract_related_uuids(value)
      value.split(',').map do |val|
        val = val.strip
        url = val.match(/<(.*)>/).try(:[], 1) || val
        next url if (UUIDTools::UUID.parse(url) rescue nil)

        begin
          route_params = Rails.application.routes.recognize_path(url)
          route_params[:id] || route_params.except(:controller, :action).values.first
        rescue
          url
        end
      end
    end
  end
end
