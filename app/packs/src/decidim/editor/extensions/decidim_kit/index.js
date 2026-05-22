import {Extension} from "@tiptap/core";

import StarterKit from "@tiptap/starter-kit";
import CodeBlock from "@tiptap/extension-code-block";
import GapCursor from "@tiptap/extension-gapcursor";
import HorizontalRule from '@tiptap/extension-horizontal-rule'
import Table from "@tiptap/extension-table";
import TableCell from "@tiptap/extension-table-cell";
import TableHeader from "@tiptap/extension-table-header";
import TableRow from "@tiptap/extension-table-row";
import TextAlign from "@tiptap/extension-text-align";
import Underline from "@tiptap/extension-underline";

import CharacterCount from "src/decidim/editor/extensions/character_count";
import Bold from "src/decidim/editor/extensions/bold";
import Dialog from "src/decidim/editor/extensions/dialog";
import Hashtag from "src/decidim/editor/extensions/hashtag";
import Heading from "src/decidim/editor/extensions/heading";
import Image from "src/decidim/editor/extensions/image";
import Float from "src/decidim/editor/extensions/float";
import Indent from "src/decidim/editor/extensions/indent";
import Link from "src/decidim/editor/extensions/link";
import Mention from "src/decidim/editor/extensions/mention";
import VideoEmbed from "src/decidim/editor/extensions/video_embed";
import Emoji from "src/decidim/editor/extensions/emoji";
import SourceCode from "src/decidim/editor/extensions/source_code";
import LetterSpacing from "src/decidim/editor/extensions/letter_spacing";
import LineHeight from "src/decidim/editor/extensions/line_height";
import Repository from "src/decidim/editor/extensions/repository";
import Video from "src/decidim/editor/extensions/video";

export default Extension.create({
    name: "decidimKit",

    addOptions() {
        return {
            characterCount: {limit: null},
            heading: {levels: [2, 3, 4, 5, 6]},
            link: {allowTargetControl: false},
            videoEmbed: false,
            image: {
                uploadDialogSelector: null,
                uploadImagesPath: null,
                contentTypes: /^image\/(jpe?g|png|svg|webp)$/i
            },
            hashtag: false,
            mention: false,
            emoji: false
        };
    },

    addExtensions() {
        const extensions = [
            StarterKit.configure({
                heading: false,
                bold: false,
                orderedList: true,
                codeBlock: false
            }),
            Bold,
            CharacterCount.configure(this.options.characterCount),
            HorizontalRule,
            Link.configure({openOnClick: false, ...this.options.link}),
            Dialog,
            Indent,
            CodeBlock,
            GapCursor,
            Table.configure({
                resizable: true,
            }),
            TableCell,
            TableHeader,
            TableRow,
            Underline,
            SourceCode,
            LetterSpacing,
            LineHeight,
            TextAlign.configure({
                types: ['heading', 'paragraph'],
            }),
            Video,
            Float
        ];

        if (this.options.repository !== false) {
          extensions.push(Repository.configure());
        }

        if (this.options.heading !== false) {
            extensions.push(Heading.configure(this.options.heading));
        }

        if (this.options.videoEmbed !== false) {
            extensions.push(VideoEmbed.configure(this.options.videoEmbed));
        }

        if (this.options.image !== false && this.options.image.uploadDialogSelector) {
            extensions.push(Image.configure(this.options.image));
        }

        if (this.options.hashtag !== false) {
            extensions.push(Hashtag.configure(this.options.hashtag));
        }

        if (this.options.mention !== false) {
            extensions.push(Mention.configure(this.options.mention));
        }

        if (this.options.emoji !== false) {
            extensions.push(Emoji.configure(this.options.emoji));
        }

        return extensions;
    }
});
