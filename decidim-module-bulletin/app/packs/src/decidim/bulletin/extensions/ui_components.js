/**
 * UI Components for the Email Builder
 * Handles all UI rendering logic
 */
export class UIComponents {
  /**
   * Renders a loading spinner
   * @returns {string} HTML for the spinner
   */
  static renderSpinner() {
    return `<div class="spinner"></div>`;
  }

  /**
   * Renders an individual asset file
   * @param {Object} file - The file object with url and title
   * @returns {string} HTML for the asset file
   */
  static renderAssetFile(file) {
    return `
      <div class="gjs-am-asset gjs-am-asset-image">
        <div class="gjs-am-preview-cont">
          <div class="gjs-am-preview" style="background-image: url(${file.url});"></div>
        </div>
        <div class="gjs-am-meta">
          <div class="gjs-am-name">${file.title}</div>
        </div>
      </div>    
    `;
  }

  /**
   * Renders the asset container with pagination
   *
   * @param {Object} i18n - The GrapesJS i18n object for translations
   * @returns {string} HTML for the asset container
   */
  static renderAssetContainer(i18n) {
    return `
      <div>
        <div class='files-list-container gjs-am-assets'>
          ${this.renderSpinner()}
        </div>
        <div class='gjs-am-assets-footer-pagination'>
          <button class='gjs-am-assets-prev-page'>${i18n.t("assetManager.prevPage")}</button>
          <button class='gjs-am-assets-next-page'>${i18n.t("assetManager.nextPage")}</button>
        </div>
      </div>
    `;
  }

  /**
   * Renders an error message
   * @param {string} message - The error message to display
   * @returns {string} HTML for the error message
   */
  static renderError(message = 'Error loading assets') {
    return `<div class="error">${message}</div>`;
  }
} 