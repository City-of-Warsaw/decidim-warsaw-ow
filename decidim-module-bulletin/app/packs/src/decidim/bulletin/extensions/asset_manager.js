import FileRepository from "./repository";
import { UIComponents } from "./ui_components";
import { PAGINATION } from "./constants";

/**
 * Asset Manager for handling file assets in the email builder
 * Manages pagination, selection, and rendering of assets
 */
export class AssetManager {
  /**
   * @param {Object} editor - The GrapesJS editor instance
   * @param {Object} props - The props object from GrapesJS
   */
  constructor(editor, props) {
    this.editor = editor;
    this.props = props;
    this.currentPage = PAGINATION.DEFAULT_PAGE;
    this.totalPages = 1;
    this.pageSize = PAGINATION.PAGE_SIZE;
    this.filesList = null;
    this.nextPageButton = null;
    this.prevPageButton = null;
  }

  /**
   * Initializes the asset manager
   */
  initialize() {
    this.setupContainer();
    this.setupEventListeners();
    this.fetchAndRender(this.currentPage);
  }

  /**
   * Sets up the container and initializes DOM references
   */
  setupContainer() {
    this.props.container.innerHTML = UIComponents.renderAssetContainer(this.editor.I18n);
    this.filesList = this.props.container.querySelector(".files-list-container");
    this.nextPageButton = this.props.container.querySelector(".gjs-am-assets-next-page");
    this.prevPageButton = this.props.container.querySelector(".gjs-am-assets-prev-page");
  }

  /**
   * Sets up event listeners for pagination buttons
   */
  setupEventListeners() {
    this.nextPageButton.addEventListener("click", () => this.handleNextPage());
    this.prevPageButton.addEventListener("click", () => this.handlePrevPage());
  }

  /**
   * Updates the state of pagination buttons based on current page
   */
  updatePaginationButtons() {
    const isFirstPage = this.currentPage <= 1;
    const isLastPage = this.currentPage >= this.totalPages;

    this.prevPageButton.style.display = isFirstPage ? "none" : "";
    this.prevPageButton.disabled = isFirstPage;
    
    this.nextPageButton.style.display = isLastPage ? "none" : "";
    this.nextPageButton.disabled = isLastPage;
  }

  /**
   * Fetches and renders assets for a specific page
   * @param {number} page - The page number to fetch
   */
  async fetchAndRender(page) {
    try {
      this.filesList.innerHTML = UIComponents.renderSpinner();
      const data = await FileRepository.fetchFiles(page, this.pageSize);
      
      this.filesList.innerHTML = data.files.map(file => UIComponents.renderAssetFile(file)).join("");
      this.totalPages = Math.max(1, Math.ceil(data.total / this.pageSize));
      this.updatePaginationButtons();
      this.setupAssetClickHandlers();
    } catch (error) {
      console.error('Error fetching assets:', error);
      this.filesList.innerHTML = UIComponents.renderError();
    }
  }

  /**
   * Sets up click handlers for asset selection
   */
  setupAssetClickHandlers() {
    const assetElements = this.filesList.querySelectorAll(".gjs-am-asset");
    assetElements.forEach(assetElement => {
      assetElement.addEventListener("click", () => this.handleAssetSelection(assetElement));
    });
  }

  /**
   * Handles asset selection when clicked
   * @param {HTMLElement} assetElement - The clicked asset element
   */
  handleAssetSelection(assetElement) {
    const previewElement = assetElement.querySelector(".gjs-am-preview");
    const nameElement = assetElement.querySelector(".gjs-am-name");
    
    const asset = {
      type: "image",
      src: previewElement.style.backgroundImage.slice(5, -2),
      title: nameElement.textContent
    };
    
    this.props.select(asset);
    this.props.close();
  }

  /**
   * Handles next page navigation
   */
  handleNextPage() {
    if (this.currentPage < this.totalPages) {
      this.currentPage += 1;
      this.fetchAndRender(this.currentPage);
    }
  }

  /**
   * Handles previous page navigation
   */
  handlePrevPage() {
    if (this.currentPage > 1) {
      this.currentPage -= 1;
      this.fetchAndRender(this.currentPage);
    }
  }
} 