import {Extension} from "@tiptap/core";

import StarterKit from "@tiptap/starter-kit";
import TextAlign from "@tiptap/extension-text-align";
import Underline from "@tiptap/extension-underline";

import CharacterCount from "src/decidim/editor/extensions/character_count";
import Bold from "src/decidim/editor/extensions/bold";
import Dialog from "src/decidim/editor/extensions/dialog";
import Indent from "src/decidim/editor/extensions/indent";
import SourceCode from "src/decidim/editor/extensions/source_code";

export default Extension.create({
    name: "documentGeneratorEditorKit",

    addOptions() {
        return {
            characterCount: {limit: null},
            heading: {levels: [2, 3, 4, 5, 6]},
        };
    },

    addExtensions() {
        const extensions = [
            StarterKit.configure({
                blockquote: false,
                codeBlock: false,
            }),
            Bold,
            CharacterCount.configure(this.options.characterCount),
            Dialog,
            Indent,
            TextAlign.configure({
                types: ['heading', 'paragraph'],
            }),
            Underline
        ];

        if (Decidim.config.config.currentUser.role === "admin") {
          extensions.push(SourceCode.configure());
        }

        return extensions;
    }
});
