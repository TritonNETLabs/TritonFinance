# Entries imported through an import session carry its id in entries.source, with
# a prefix the app matches on to update them on a repeated import and to skip
# them in a Monarch import. RenameSureImportRecords left the old prefix. Where an
# entry was imported again under the new name, both rows stay as they are, since
# the source is unique together with the account and external id.
class RenameSureImportSessionSources < ActiveRecord::Migration[8.1]
  OLD_PREFIX = "sure_import_session:"
  NEW_PREFIX = "triton_finance_import_session:"

  def up
    rename_prefix(OLD_PREFIX, NEW_PREFIX)
  end

  def down
    rename_prefix(NEW_PREFIX, OLD_PREFIX)
  end

  private
    def rename_prefix(from, to)
      renamed = "#{connection.quote(to)} || substr(entries.source, #{from.length + 1})"

      execute <<~SQL.squish
        UPDATE entries SET source = #{renamed}
        WHERE starts_with(entries.source, #{connection.quote(from)})
          AND NOT EXISTS (
            SELECT 1 FROM entries duplicates
            WHERE duplicates.account_id = entries.account_id
              AND duplicates.external_id = entries.external_id
              AND duplicates.source = #{renamed}
          )
      SQL
    end
end
