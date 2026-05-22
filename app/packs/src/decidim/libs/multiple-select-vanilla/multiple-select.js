/**
 * Multiple-Select-Vanilla
 * @author zhixin wen <wenzhixin2010@gmail.com>
 */
import { MultipleSelectOption } from 'multiple-select-vanilla';
import { ExtendedMultipleSelectInstance } from './extended-multiple-select-instance';
import English from "./locales/multiple-select-en-US";
import Constants from "./constants";

/**
 * The multiplseSelect function is your entry to creating a MultipleSelect instance on any HTML Select Element.
 * You can provide a query selector as a string, a html node or an array of html nodes
 * @param {ArrayLike<Node> | Node | string} selector
 * @param {Partial<Omit<MultipleSelectOption, 'onHardDestroy' | 'onAfterHardDestroy'>>} config
 * @returns {ExtendedMultipleSelectInstance | ExtendedMultipleSelectInstance[]}
 */
export const multipleSelect = (selector, config = {}) => {
    if (typeof selector === 'string') {
        return _multipleSelect(document.querySelectorAll(selector), config);
    }
    if (selector instanceof Node) {
        return _multipleSelect([selector], config);
    }
    return _multipleSelect(selector, config);
};

/**
 *
 * @param {ArrayLike<Node>} nodeList
 * @param {Partial<MultipleSelectOption>} config
 * @returns {ExtendedMultipleSelectInstance | ExtendedMultipleSelectInstance[]}
 * @private
 */
function _multipleSelect(nodeList, config) {
    // static list
    const nodes = Array.from(nodeList);
    const instances = [];

    for (let i = 0; i < nodes.length; i++) {
        const node = nodes[i];
        try {
            // destroy any previous element when found prior to recreating it
            if (node._multipleSelect !== undefined) {
                node._multipleSelect.destroy();
                delete node._multipleSelect;
            }

            node._multipleSelect = new ExtendedMultipleSelectInstance(
                node,
                config || {}
            );
            node._multipleSelect.init();

            // when a hard destroyed is called, we need to first delete the _multipleSelect instance before the DOM Element is removed
            // then after it's destroyed, we'll also have to nullify the instance
            const msOptions = node._multipleSelect.getOptions(false);
            msOptions.onHardDestroy = () => delete node._multipleSelect;
            msOptions.onAfterHardDestroy = () => (instances[i] = null);

            instances.push(node._multipleSelect);
        } catch (e) {
            console.error(e);
        }
    }

    return instances.length === 1 ? instances[0] : instances;
}

multipleSelect.defaults = Constants.DEFAULTS;
multipleSelect.locales = { ...English }; // load English as default locale
multipleSelect.methods = Constants.METHODS;

if (window !== undefined) {
  window.multipleSelect = multipleSelect;
}