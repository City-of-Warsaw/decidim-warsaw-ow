import { createCharacterCounter } from 'src/decidim/input_character_counter'

export function fixTranslatableFieldTab(element = document) {
    element.querySelectorAll('.tabs-title a[role="tab"]')
      .forEach(tab => {
          const panelId = tab.href.split('#')[1];
          if (panelId) {
            tab.setAttribute('aria-controls', tab.href.split('#')[1])
          }
      });
}

export const initializeInputCounter = (element) => {
    $(element).find('input[type="text"], textarea, .editor>input[type="hidden"]').each((_index, el) => createCharacterCounter($(el)))
}

export const updateRepeatableFieldTabIds = (rootElement) => {
    rootElement.querySelectorAll('.tabs a').forEach(link => {
        const id = link.hash.slice(1);
        const panel = rootElement.querySelector(`#${id}`);
        link.setAttribute('aria-controls', id);
        panel.setAttribute('aria-labelledby', link.id);
    })
}

export function updateFormValidation(form) {
    if (!$(form).length || !form instanceof HTMLFormElement) {
        return;
    }
    $(form).foundation('_reflow', 'abide');
}