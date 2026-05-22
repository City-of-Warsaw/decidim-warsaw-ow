import pl from "grapesjs/locale/pl";
import en from "grapesjs/locale/en";
import newsletterPlugin from "grapesjs-preset-newsletter";
import { 
  EDITOR_CONFIG, 
  NEWSLETTER_BLOCKS, 
  additionalPolishLocales,
  additionalEnglishLocales
} from "./constants";

/**
 * Editor Configuration for GrapesJS
 * Handles all editor configuration and setup
 */
export class EditorConfig {
  /**
   * Gets the i18n configuration for the editor
   * @param {string} locale - The locale to use
   * @returns {Object} The i18n configuration object
   */
  static getI18nConfig(locale) {
    return {
      locale: locale,
      debug: true,
      detectLocale: false,
      messages: { pl, en },
      messagesAdd: {
        pl: additionalPolishLocales,
        en: additionalEnglishLocales
      }
    };
  }

  /**
   * Gets the newsletter plugin options
   * @returns {Object} The newsletter plugin configuration
   */
  static getNewsletterPluginOptions() {
    return {
      blocks: NEWSLETTER_BLOCKS
    };
  }

  /**
   * Gets the complete editor configuration
   * @param {HTMLElement} container - The container element for the editor
   * @param {string} locale - The locale to use
   * @returns {Object} The complete editor configuration object
   */
  static getEditorConfig(container, locale) {
    return {
      telemetry: EDITOR_CONFIG.TELEMETRY,
      container: container,
      storageManager: EDITOR_CONFIG.STORAGE_MANAGER,
      assetManager: EDITOR_CONFIG.ASSET_MANAGER,
      i18n: this.getI18nConfig(locale),
      plugins: [newsletterPlugin],
      pluginsOpts: {
        [newsletterPlugin]: this.getNewsletterPluginOptions()
      },
      style: EDITOR_CONFIG.STYLE
    };
  }
} 