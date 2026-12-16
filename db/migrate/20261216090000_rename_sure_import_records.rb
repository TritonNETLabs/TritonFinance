# Databases from before the rebrand store old names as data, and the app finds
# these rows by value:
# - imports.type holds the STI class SureImport (now TritonFinanceImport), and
#   import_sessions only accepts the class its check constraint names
# - Financekit matches the conflict resolution keep_sure
# - MobileDevice finds the shared mobile client by name and callback, so the
#   tokens of "Sure Mobile" would no longer count as the mobile app's
# Fresh databases already have the new names, so up changes nothing there.
class RenameSureImportRecords < ActiveRecord::Migration[8.1]
  RENAMES = {
    import_class: %w[SureImport TritonFinanceImport],
    resolution: %w[keep_sure keep_triton_finance],
    mobile_client_name: [ "Sure Mobile", "Triton Finance Mobile" ],
    mobile_callback: %w[sureapp://oauth/callback tritonfinanceapp://oauth/callback]
  }.freeze

  def up
    rename_stored_values(RENAMES)
  end

  def down
    rename_stored_values(RENAMES.transform_values(&:reverse))
  end

  private
    def rename_stored_values(renames)
      from = renames.transform_values { |(old_value, _)| connection.quote(old_value) }
      to = renames.transform_values { |(_, new_value)| connection.quote(new_value) }

      execute "UPDATE imports SET type = #{to[:import_class]} WHERE type = #{from[:import_class]}"
      remove_check_constraint :import_sessions, name: "chk_import_sessions_import_type", if_exists: true
      execute "UPDATE import_sessions SET import_type = #{to[:import_class]} WHERE import_type = #{from[:import_class]}"
      change_column_default :import_sessions, :import_type, renames[:import_class].last
      add_check_constraint :import_sessions, "import_type = #{to[:import_class]}", name: "chk_import_sessions_import_type"
      execute "UPDATE financekit_conflicts SET resolution = #{to[:resolution]} WHERE resolution = #{from[:resolution]}"
      execute <<~SQL.squish
        UPDATE oauth_applications SET name = #{to[:mobile_client_name]}, redirect_uri = #{to[:mobile_callback]}
        WHERE name = #{from[:mobile_client_name]} AND redirect_uri = #{from[:mobile_callback]}
      SQL
    end
end
