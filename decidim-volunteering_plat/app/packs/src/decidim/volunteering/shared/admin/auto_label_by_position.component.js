export default class AutoLabelByPositionComponent {
    constructor(options = {}) {
        this.listSelector = options.listSelector;
        this.labelSelector = options.labelSelector;
        this.onPositionComputed = options.onPositionComputed;

        this.run();
    }

    run() {
        const $list = $(this.listSelector);

        $list.each((idx, el) => {
            const $label = $(el).find(this.labelSelector);
            const $labelCounter = $label.parent().find('.counter')
            const $counter = $(`<span class="counter"> ${idx + 1}</span>`)

            if ($labelCounter.length) {
                $labelCounter.html(` ${idx + 1}`)
            } else {
                $counter.insertBefore($label)
            }

            if (this.onPositionComputed) {
                this.onPositionComputed(el, idx);
            }
        });
    }
}
