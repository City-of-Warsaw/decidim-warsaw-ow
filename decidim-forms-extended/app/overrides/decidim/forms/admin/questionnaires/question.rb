# frozen_string_literal: true

Deface::Override.new(virtual_path: "decidim/forms/admin/questionnaires/_question",
                     name: "add_short_answer_with_format",
                     insert_before: ".questionnaire-question-matrix-rows",
                     text: <<~EODIV,
      <div class="row column questionnaire-question-short-answer-with-format">
        <%=
          form.select(
            :short_answer_format,
            Decidim::Forms::Extended::ShortAnswerFormats.formats_for_select,
            disabled: !editable
          )
        %>
      </div>
EODIV
                   :original => "dc37ea2a804a94dfe0e8a60563525d144c0e7a6b" 
)
