import grapesjs from "grapesjs";
import "grapesjs/dist/css/grapes.min.css";
import { EmailBuilder } from "./extensions/email_builder";
import { EditorConfig } from "./extensions/editor_config";
import { AssetManager } from "./extensions/asset_manager";
import {edit} from "ace-builds";

/**
 * Main initialization for the Email Builder
 * Sets up the GrapesJS editor and initializes the email builder
 */
document.addEventListener("DOMContentLoaded", () => {
  console.log("Init Email Builder form");
  
  const editorContainer = document.querySelector("div.grapejs-editor");
  if (!editorContainer?.dataset?.inputElementId) {
    console.warn("Email builder container or input element ID not found");
    return;
  }

  try {
    // Get the locale
    const locale = document.documentElement.lang ?? "pl";
    
    // Get the editor configuration directly from EditorConfig
    const editorConfig = EditorConfig.getEditorConfig(editorContainer, locale);

    // Initialize GrapesJS editor
    const editor = grapesjs.init(editorConfig);

    // Create and initialize the email builder with the editor instance
    const emailBuilder = new EmailBuilder(editorContainer.dataset.inputElementId);
    emailBuilder.initialize(editor);

    editor.on('load', () => {
      const sm = editor.StyleManager;
      const fontProp = sm.getProperty('typography', 'font-family');
      const engramWarsawFont = { id: "Engram Warsaw, Arial, Helvetica, sans-serif", label: 'Engram Warsaw' }
      if (fontProp) {
        const currentOptions = fontProp.get('options') || [];
        const fonts = [...currentOptions, engramWarsawFont]
          .sort((current, next) => current.label < next.label ? -1 : (current.label > next.label ? 1 : 0));
        fontProp.set('options', fonts);
      } else {
        sm.addProperty('typography', {
          name: 'Font Family',
          property: 'font-family',
          type: 'select',
          options: [engramWarsawFont]
        });
      }
      editor.Css.setRule('img', 'max-width: 100%; display: block; height: auto;')
    });


    // Set up asset management separately
    editor.on("asset:custom", (props) => {
      if (!props.open) {
        return;
      }
      
      try {
        const assetManager = new AssetManager(editor, props);
        assetManager.initialize();
      } catch (error) {
        console.error("Error initializing asset manager:", error);
      }
    });
  } catch (error) {
    console.error("Failed to initialize email builder:", error);
  }
}); 
