import {Uploader} from "src/decidim/direct_uploads/uploader";
import icon from "src/decidim/refactor/moved/icon";
import {escapeHtml} from "src/decidim/utilities/text";

const STATUS = {
  VALIDATED: "validated",
  ERROR: "error"
}

document.addEventListener("DOMContentLoaded", function () {
  const modals = document.querySelectorAll("[id^='dialog-title-']");

  modals.forEach((modal) => {
    const modalId = modal.id.replace("dialog-title-", "");
    const button = document.getElementById(`file_modal_add_file_button-${modalId}`);
    const input = document.getElementById(`files-${modalId}`);

    if (button && input) {
      button.addEventListener("keypress", (event) => {
        if (event.key === "Enter") {
          event.preventDefault();
          input.click();
        }
      });
    }
  });
})

// This class handles logic inside upload modal, but since modal is not inside the form
// logic here moves "upload items" / hidden inputs to form.
export default class UploadModal {
  constructor(button, options = {}) {
    // Button that opens the modal.
    this.button = button;

    // The provided options contains the options passed from the view in the
    // `data-upload` attribute as a JSON.
    let providedOptions = {};
    try {
      // The providedOptions can contain the following keys:
      // - addAttribute - Field name / attribute of resource (e.g. avatar)
      // - resourceName - The resource to which the attribute belongs (e.g. user)
      // - resourceClass - Ruby class of the resource (e.g. Decidim::User)
      // - multiple - Defines if multiple files can be uploaded
      // - titled - Defines if file(s) can have titles
      // - maxFileSize - Defines maximum file size in bytes
      // - formObjectClass - Class of the current form object (e.g. Decidim::AccountForm)
      providedOptions = JSON.parse(button.dataset.upload);
    } catch (_e) {
      // Do not care about the parse errors, just skip the provided options.
    }

    this.options = Object.assign(providedOptions, options)

    this.modal = document.querySelector(`#${button.dataset.dialogOpen}`);
    this.saveButton = this.modal.querySelector("button[data-dropzone-save]");
    this.cancelButton = this.modal.querySelector("button[data-dropzone-cancel]");
    this.modalTitle = this.modal.querySelector("[data-dialog-title]");
    this.dropZone = this.modal.querySelector("[data-dropzone]");
    this.tooManyFilesNotification = this.modal.querySelector("[data-too-many-files-notification]");

    this.emptyItems = this.modal.querySelector("[data-dropzone-no-items]");
    this.uploadItems = this.modal.querySelector("[data-dropzone-items]");
    this.input = this.dropZone.querySelector("input[type=file]");
    this.items = []

    this.attachmentCounter = 0;
    this.locales = JSON.parse(this.uploadItems.dataset.locales);

    this.updateDropZone();
  }

  uploadFiles(files) {
    const totalFiles = this.items.length + files.length;
    this.saveButton.disabled = totalFiles > this.getFilesLimit();
    this.setTooManyFilesNotificationVisibility(totalFiles > this.getFilesLimit());

    if (this.options.multiple) {
      Array.from(files).forEach((file) => this.uploadFile(file))
    } else if (!this.uploadItems.children.length) {
      this.uploadFile(files[0])
    }
  }

  uploadFile(file) {
    const uploader = new Uploader(this, {
      file: file,
      url: this.input.dataset.directUploadUrl,
      attachmentName: file.name
    });

    // WUM-2854: forms that pass accept_extensions (event gallery and attachments) reject other formats before upload.
    if (!this.acceptsFile(file)) {
      uploader.errors = [this.locales.extension_not_allowed]
    }

    const item = this.createUploadItem(file, uploader.errors)

    // add the item to the DOM, before validations
    this.uploadItems.appendChild(item);
    this.updateDropZone();

    if (!uploader.errors.length) {
      uploader.upload.create((error, blob) => {
        if (error) {
          uploader.errors = [error]
          this.uploadItems.replaceChild(this.createUploadItem(file, [error], {value: 100}), item);
          this.updateDropZone();

        } else {
          // attach the file hash to submit the form, when the file has been uploaded
          file.hiddenField = blob.signed_id

          // since the validation step is async, we must wait for the responses
          uploader.validate(blob.signed_id).then(() => {
            if (uploader.errors.length) {
              this.uploadItems.replaceChild(this.createUploadItem(file, uploader.errors, {value: 100}), item)
            } else if (item.isConnected) {
              // add only the validated files to the array of File(s), unless removed while uploading
              this.addItem(file, item)
              this.autoloadImage(item, file)
            }

            this.updateDropZone();
          });
        }
      });
    }
  }

  acceptsFile(file) {
    const accepted = (this.input.accept || "").split(",").map((extension) => extension.trim().toLowerCase()).filter(Boolean)
    return !accepted.length || accepted.some((extension) => file.name.toLowerCase().endsWith(extension))
  }

  autoloadImage(container, file) {
    // if the mime type is not from an image, skip previewing
    if (!(/image/).test(file.type)) {
      return
    }

    if (file.previewSrc) {
      container.querySelector("img").src = file.previewSrc
      return
    }

    const reader = new FileReader();
    reader.readAsDataURL(file);
    reader.onload = ({target: {result}}) => {
      const img = container.querySelector("img")
      img.src = result
    }
  }

  preloadFiles(element) {
    // WUM-2854: synchronous (the preview reuses the image URL instead of fetching it), so opening the dialog while the
    // page still loads cannot preload the files twice and keep a removed duplicate.
    const {src} = element.querySelector("img") || {}

    // since we cannot know the exact mime-type of the file,
    // we assume as "image/*" if it has the src attribute in order to load the preview
    const file = new File([], element.dataset.filename, {type: src ? "image/*" : ""})
    const item = this.createUploadItem(file, [], {...element.dataset, value: 100})

    file.attachmentId = element.dataset.attachmentId
    // After the dialog was saved, a kept file has its signed id only in the hidden input, not in data-hidden-field.
    file.hiddenField = element.dataset.hiddenField || element.querySelector("input[name$='[file]']")?.value
    file.previewSrc = src

    this.uploadItems.appendChild(item);
    this.addItem(file, item)
    this.autoloadImage(item, file)
    this.updateDropZone();
  }

  // WUM-2854: the form pairs each file with the title input at the same position in the dialog, so the files are kept
  // in the dialog order, even when uploads finish in a different order.
  addItem(file, item) {
    file.uploadItem = item
    this.items.push(file)
    const order = Array.from(this.uploadItems.children)
    this.items.sort((first, second) => order.indexOf(first.uploadItem) - order.indexOf(second.uploadItem))
  }

  getOrdinalNumber() {
    const nextOrdinalNumber = this.attachmentCounter;
    this.attachmentCounter += 1;
    return nextOrdinalNumber;
  }

  updateDropZone() {
    // NOTE: since the FileList HTML attribute of input[type="file"] cannot be set (read-only),
    // we cannot check this.input.files.length when some item is removed
    const {children: files} = this.uploadItems
    const inputHasFiles = files.length > 0
    this.uploadItems.hidden = !inputHasFiles;

    // Disabled save button when any children have data-state="error"
    const tooManyFilesUploaded = files.length > this.getFilesLimit();
    // WUM-2854: saving while a file still uploads paired the titles with the wrong files, so saving waits for uploads.
    const uploading = Array.from(files).some((item) => item.dataset.state !== STATUS.ERROR && !this.items.some(({ uploadItem }) => uploadItem === item));
    this.saveButton.disabled = Array.from(files).filter(({ dataset: { state } }) => state === STATUS.ERROR).length > 0 || tooManyFilesUploaded || uploading;

    this.setTooManyFilesNotificationVisibility(tooManyFilesUploaded);

    // Only allow to continue the upload when the multiple option is true (default: false)
    const continueUpload = !files.length || this.options.multiple
    this.input.disabled = !continueUpload
    if (continueUpload) {
      this.emptyItems.classList.remove("is-disabled");
      this.emptyItems.querySelector("label").removeAttribute("disabled");
    } else {
      this.emptyItems.classList.add("is-disabled");
      this.emptyItems.querySelector("label").disabled = true;
    }
  }

  createUploadItem(file, errors, opts = {}) {
    const okTemplate = `
      <img src="data:," alt="" />
      <span class="upload-modal__span">${escapeHtml(file.name)}</span>
    `

    const errorTemplate = `
      <div>${icon("error-warning-line")}</div>
      <div>
        <span class="upload-modal__span">${escapeHtml(file.name)}</span>
        <span>${this.locales.validation_error}</span>
        <ul>${errors.map((error) => `<li>${error}</li>`).join("\n")}</ul>
      </div>
    `

    const titleInputId = `upload-title-${this.getOrdinalNumber()}`
    const titleTemplate = `
      <img src="data:," alt="" />
      <div>
        <div>
          <label>${this.locales.filename}</label>
          <span class="upload-modal__span">${escapeHtml(file.name)}</span>
        </div>
        <div>
          <label for="${titleInputId}">${this.locales.title}</label>
          <input class="sm" type="text" value="${escapeHtml(opts.title || file.name)}" id="${titleInputId}" />
        </div>
      </div>
    `

    let state = STATUS.VALIDATED
    let content = okTemplate
    let template = "ok"

    if (errors.length) {
      state = STATUS.ERROR
      content = errorTemplate
      template = "error"
    }

    if (!errors.length && this.options.titled) {
      content = titleTemplate
      template = "titled"
    }

    const attachmentId = opts.attachmentId
      ? `data-attachment-id="${opts.attachmentId}"`
      : ""
    const fullTemplate = `
      <li ${attachmentId} data-filename="${escapeHtml(file.name)}" data-state="${state}">
        <div data-template="${template}">
          ${content.trim()}
          <button>${this.locales.remove}</button>
        </div>
        <progress max="100" value="${opts.value || 0}"></progress>
      </li>`

    const div = document.createElement("div")
    div.innerHTML = fullTemplate.trim()

    const container = div.firstChild

    // append the listeners to the template
    container.querySelector("button").addEventListener("click", this.handleButtonClick.bind(this))

    return container;
  }

  handleButtonClick({currentTarget}) {
    const item = currentTarget.closest("[data-filename]")

    // remove item from DOM
    item.remove();

    // mark item as removable from the array of File(s), if exists (it could be non-validated)
    // WUM-2854: matched by the dialog row, not by the file name, which two files can share.
    const file = this.items.find(({uploadItem}) => uploadItem === item)
    if (file) {
      file.removable = true
    }

    this.updateDropZone();
  }

  setProgressBar(name, value) {
    const items = Array.from(this.uploadItems.querySelectorAll("[data-filename]"));
    const item = items.filter((el) => el.dataset.filename === name).pop();
    if (item) {
      item.querySelector("progress").value = value;
    }
  }

  updateAddAttachmentsButton() {
    if (this.uploadItems.children.length === 0) {
      this.button.innerHTML = this.modalTitle.dataset.addlabel;
    } else {
      this.button.innerHTML = this.modalTitle.dataset.editlabel;
    }

    const requiredCheckbox = this.button.nextElementSibling
    if (requiredCheckbox) {
      requiredCheckbox.checked = this.uploadItems.children.length > 0
    }
  }

  cleanAllFiles() {
    this.items = []
    this.uploadItems.textContent = ""
    this.updateDropZone();
  }

  getFilesLimit() {
    return this.options.filesLimit || Infinity;
  }

  setTooManyFilesNotificationVisibility(visible) {
    this.tooManyFilesNotification.classList.toggle('hidden', !visible);
    this.tooManyFilesNotification.setAttribute('aria-hidden', !visible ? 'true' : 'false');
  }
}
