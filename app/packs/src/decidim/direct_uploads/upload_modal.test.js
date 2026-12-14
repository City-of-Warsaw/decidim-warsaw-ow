/* global jest */
/**
 * @jest-environment jsdom
 */

// WUM-2854: editing event and offer files mixed up titles, kept removed files and duplicated files.
const pendingUploads = [];
jest.mock("src/decidim/direct_uploads/uploader", () => ({
  Uploader: class {
    constructor(modal, { file }) {
      this.errors = [];
      this.upload = { create: (callback) => pendingUploads.push({ file, callback }) };
    }

    validate() {
      return Promise.resolve();
    }
  }
}), { virtual: true });
jest.mock("src/decidim/refactor/moved/icon", () => () => "", { virtual: true });
jest.mock("src/decidim/utilities/text", () => ({ escapeHtml: (text) => text }), { virtual: true });

import UploadModal from "src/decidim/direct_uploads/upload_modal";

const flush = () => new Promise((resolve) => setTimeout(resolve, 0));

const buildModal = () => {
  document.body.innerHTML = `
    <button id="button" data-dialog-open="modal" data-upload='{"multiple":true,"titled":true}'></button>
    <div id="modal">
      <h2 data-dialog-title></h2>
      <p data-too-many-files-notification></p>
      <div data-dropzone><input type="file"></div>
      <ul data-dropzone-items data-locales="{}"></ul>
      <div data-dropzone-no-items><label></label></div>
      <button data-dropzone-save></button><button data-dropzone-cancel></button>
    </div>`;
  return new UploadModal(document.getElementById("button"));
};

const savedFile = (html) => {
  const element = document.createElement("div");
  element.innerHTML = html.trim();
  return element.firstChild;
};

const rows = () => Array.from(document.querySelectorAll("[data-dropzone-items] li"));

describe("UploadModal", () => {
  beforeEach(() => {
    pendingUploads.length = 0;
  });

  it("keeps the files in the dialog order when uploads finish in another order", async () => {
    const modal = buildModal();
    modal.uploadFiles([new File(["a"], "a.png"), new File(["b"], "b.png")]);

    pendingUploads.reverse().forEach(({ file, callback }) => callback(null, { "signed_id": file.name }));
    await flush();

    expect(modal.items.map(({ name }) => name)).toEqual(["a.png", "b.png"]);
  });

  it("does not allow saving while a file still uploads", async () => {
    const modal = buildModal();
    modal.uploadFiles([new File(["a"], "a.png"), new File(["b"], "b.png")]);
    expect(modal.saveButton.disabled).toBe(true);

    pendingUploads.shift().callback(null, { "signed_id": "b" });
    await flush();
    expect(modal.saveButton.disabled).toBe(true);

    pendingUploads.shift().callback(null, { "signed_id": "a" });
    await flush();
    expect(modal.saveButton.disabled).toBe(false);
  });

  it("marks the removed row, even when another file has the same name", () => {
    const modal = buildModal();
    modal.preloadFiles(savedFile('<div data-attachment-id="1" data-filename="same.png"></div>'));
    modal.preloadFiles(savedFile('<div data-attachment-id="2" data-filename="same.png"></div>'));

    rows()[1].querySelector("button").click();

    expect(modal.items.map(({ attachmentId, removable }) => [attachmentId, Boolean(removable)])).toEqual([["1", false], ["2", true]]);
  });

  it("preloads saved files at once, so opening the dialog during page load cannot load them twice", () => {
    const modal = buildModal();
    modal.preloadFiles(savedFile('<div data-attachment-id="1" data-filename="photo.png"><img src="/photo.png"></div>'));

    expect(modal.items).toHaveLength(1);
    expect(rows()[0].querySelector("img").src).toBe("http://localhost/photo.png");
  });

  it("reads the signed id of a kept file from the hidden input written when the dialog was saved", () => {
    const modal = buildModal();
    modal.preloadFiles(savedFile('<div data-attachment-id="1" data-filename="doc.pdf"><input type="hidden" name="event[add_documents][0][file]" value="signed"></div>'));

    expect(modal.items[0].hiddenField).toBe("signed");
  });
});
