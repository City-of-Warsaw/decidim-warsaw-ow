import { Node } from '@tiptap/core'
import SourceCodeDialog from "./source_code_dialog";
import { html_beautify } from 'js-beautify'

const SourceCode = Node.create({
    name: 'sourceCode',

    addCommands() {
        return {
            showSourceCode: () => async ({dispatch}) => {
                if (dispatch) {
                    const sourceCodeDialog = new SourceCodeDialog(this.editor)
                    const dialogState = await sourceCodeDialog.toggle({ content: html_beautify(this.editor.getHTML()) })

                    if (dialogState !== "save") {
                        return false;
                    }

                    this.editor.commands.setContent(sourceCodeDialog.getEditorValue(), true);
                }
            }
        }
    }
})

export default SourceCode
