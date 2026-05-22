import createEditableFormExtended from "src/decidim/forms/extended/admin"
const decidimsCreateEditableForm= window.Decidim.createEditableForm

window.Decidim.createEditableForm = () => {
  decidimsCreateEditableForm();
  createEditableFormExtended();
}
