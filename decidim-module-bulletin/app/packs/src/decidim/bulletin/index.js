// Main entry point for the Email Builder module
// Provides a clean public API for all email builder functionality

// Core classes
export { EmailBuilder } from './extensions/email_builder';
export { AssetManager } from './extensions/asset_manager';
export { EditorConfig } from './extensions/editor_config';
export { UIComponents } from './extensions/ui_components';

// Data layer
export { default as FileRepository } from './extensions/repository';

// Constants and configuration
export {
  LOCALE_DEFAULTS,
  PAGINATION,
  EDITOR_CONFIG,
  NEWSLETTER_BLOCKS,
  additionalPolishLocales
} from './extensions/constants';

// Default export for easy importing
export { default as EmailEditor } from './email_editor';

// Re-export the main initialization function
import './email_editor'; 