# This migration comes from decidim_volunteering_plat (originally 20250630102146)
class AddVerificationCommentFieldToInstitution < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_institutions, :verification_comment, :text, null: true, comment: "Comment provided by the admin when rejecting an institution"
    remove_column :decidim_volunteering_institutions, :logo
  end
end
