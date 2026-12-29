class MediaFilePolicy < DefaultPolicy
  def show?
    # use permissions of related MediaEntry:
    return unless (entry = MediaEntry.unscoped.find(record.media_entry_id))

    # either public allowed
    return true if entry.get_full_size?

    # everything below is about a person: without one there is nothing to
    # compare (an entry of a delegation has no responsible user either)
    return false if user.nil?

    # … by 'responsible' role
    return true if user == entry.responsible_user or entry.delegation_with_user?(user)

    # OR via user permissions, BUT only if published!
    return false unless user.present? && entry.is_published

    # … by user permission
    return true if Permissions::MediaEntryUserPermission
      .permitted_for?(
        :get_full_size,
        user: user,
        resource: entry)

    # … by group permission
    return true if Permissions::MediaEntryGroupPermission
      .exists?(
        group_id: user.groups.map(&:id),
        get_full_size: true,
        media_entry_id: entry.id)

    # or not
    false
  end
end
