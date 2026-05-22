/**
 * Main Email Builder Class
 * Responsible ONLY for email content building and management
 */
export class EmailBuilder {
  /**
   * @param {string} inputElementId - The ID of the input element to store content
   */
  constructor(inputElementId) {
    this.inputElementId = inputElementId;
    this.editor = null;
  }

  /**
   * Initializes the email builder with a GrapesJS editor instance
   * @param {Object} editor - The GrapesJS editor instance
   */
  initialize(editor) {
    try {
      this.editor = editor;
      this.setupEventHandlers();
    } catch (error) {
      console.error('Error initializing email builder:', error);
      this.handleInitializationError(error);
    }
  }

  /**
   * Sets up event handlers for the editor
   */
  setupEventHandlers() {
    this.editor.on("load", () => this.handleEditorLoad());
    this.editor.on("update", () => this.handleEditorUpdate());
  }

  /**
   * Handles editor load event
   */
  handleEditorLoad() {
    const savedHtml = document.getElementById(this.inputElementId).value;
    if (!savedHtml) return;

    try {
      const { bodyContent, styles } = this.extractBodyContent(savedHtml);
      this.editor.setComponents(bodyContent);
      if (styles) {
        this.editor.setStyle(styles);
      }
    } catch (error) {
      console.error('Error loading saved content:', error);
    }
  }

  /**
   * Handles editor update event
   */
  handleEditorUpdate() {
    try {
      const html = this.editor.getHtml();
      const css = this.editor.getCss();
      const content = this.generateFullContent(html, css);
      
      document.getElementById(this.inputElementId).value = content;
    } catch (error) {
      console.error('Error updating content:', error);
    }
  }

  /**
   * Extracts body content and styles from HTML
   * @param {string} html - The HTML content to process
   * @returns {Object} Object containing bodyContent and styles
   */
  extractBodyContent(html) {
    if (!html.includes("<!DOCTYPE html>")) {
      return { bodyContent: html, styles: "" };
    }

    const parser = new DOMParser();
    const doc = parser.parseFromString(html, "text/html");
    const bodyContent = doc.body.innerHTML;
    const styles = doc.querySelector("style")?.innerHTML || "";

    return { bodyContent, styles };
  }

  /**
   * Generates full HTML content with styles
   * @param {string} html - The HTML content
   * @param {string} css - The CSS styles
   * @returns {string} Complete HTML document with styles
   */
  generateFullContent(html, css) {
    return `
      <!DOCTYPE html>
      <div>
        <style>${css}</style>
        ${html}
      </div>  
    `;
  }

  /**
   * Validates HTML content
   * @param {string} html - The HTML content to validate
   * @returns {boolean} True if HTML is valid
   */
  isValidHtml(html) {
    if (!html || typeof html !== 'string') {
      return false;
    }
    return true;
  }

  /**
   * Sanitizes HTML content (basic implementation)
   * @param {string} html - The HTML content to sanitize
   * @returns {string} Sanitized HTML content
   */
  sanitizeHtml(html) {
    // Basic sanitization - in a real application, you might want to use a proper sanitizer
    return html.replace(/<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>/gi, '');
  }

  /**
   * Handles initialization errors
   * @param {Error} error - The error that occurred
   */
  handleInitializationError(error) {
    // You could show a user-friendly error message here
    console.error('Email builder initialization failed:', error);
  }

  /**
   * Gets the current editor instance
   * @returns {Object|null} The editor instance or null if not initialized
   */
  getEditor() {
    return this.editor;
  }

  /**
   * Destroys the editor instance
   */
  destroy() {
    if (this.editor) {
      this.editor.destroy();
      this.editor = null;
    }
  }
} 