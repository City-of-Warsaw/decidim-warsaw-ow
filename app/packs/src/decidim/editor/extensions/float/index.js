import { Extension } from '@tiptap/core'

export const Float = Extension.create({
  name: 'float',

  addOptions() {
    return {
      types: ['image', 'videoEmbed'],
    }
  },

  addGlobalAttributes() {
    return [
      {
        types: this.options.types,
        attributes: {
          float: {
            default: 'none',
            parseHTML: (element) => {
              const styleFloat = (element.style?.float || '').toLowerCase()
              if (styleFloat === 'left' || styleFloat === 'right') return styleFloat
              return 'none'
            },
            renderHTML: (attributes) => {
              const value = attributes.float ?? 'none'
              if (value === 'none') return {}

              return {
                style: `float: ${value};`,
              }
            },
          },
        },
      },
    ]
  },

  addCommands() {
    return {
      setFloat:
        (value) =>
          ({ state, dispatch }) => {
            const { selection } = state
            const { from, to } = selection

            let updated = false

            state.doc.nodesBetween(from, to, (node, pos) => {
              if (!this.options.types.includes(node.type.name)) return

              const current = (node.attrs?.float ?? 'none')
              if (current === value) return

              updated = true
              if (dispatch) {
                dispatch(
                  state.tr.setNodeMarkup(pos, undefined, {
                    ...node.attrs,
                    float: value,
                  }),
                )
              }
            })

            return updated
          },

      unsetFloat:
        () =>
          ({ commands }) => {
            return commands.setFloat('none')
          },
    }
  },
})

export default Float;