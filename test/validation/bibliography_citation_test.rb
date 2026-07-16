# frozen_string_literal: true

require_relative "../test_helper"
require_relative "fixture_repository"

class BibliographyCitationTest < Minitest::Test
  include FixtureRepository

  def test_zero_byte_bibliography_is_valid_without_references
    build_complete_repository
    remove_bibliography_dependencies
    write("_references/references.bib", "")

    result = validate!

    assert_empty result.bibliography_citekeys
  end

  def test_empty_comment_only_bibliography_is_valid_without_references
    build_complete_repository
    remove_bibliography_dependencies
    write("_references/references.bib", "% Intentionally empty until canonical content is added.\n")

    result = validate!

    assert_empty result.bibliography_citekeys
  end

  def test_full_bibtex_parser_rejects_malformed_and_incomplete_entries
    build_complete_repository
    write("_references/references.bib", "@article{paper1, title = {Unclosed}\n")
    assert_validation_error(/malformed BibTeX/) { validate! }

    write("_references/references.bib", "@article{paper1, title = {Incomplete}}\n")
    assert_validation_error(/missing required metadata for @article/) { validate! }
  end

  def test_duplicate_source_citekeys_are_rejected_before_parser_renaming
    build_complete_repository
    bibliography = File.read(File.join(@tmpdir, "_references/references.bib"))
    write("_references/references.bib", bibliography + bibliography)

    assert_validation_error(/duplicate BibTeX citekey `paper1`/) { validate! }
  end

  def test_publication_metadata_must_match_its_bibtex_entry
    build_complete_repository
    bibliography = File.read(File.join(@tmpdir, "_references/references.bib"))
                        .sub("A pediatric ERAS paper", "A different title")
                        .sub("Example Journal", "A different journal")
                        .sub("{2026}", "{2025}")
                        .sub("10.0000/example", "10.0000/different")
                        .sub("12345678", "87654321")
    write("_references/references.bib", bibliography)

    error = assert_validation_error(/publication title .* must match BibTeX title/) { validate! }
    assert_match(/publication year .* must match BibTeX year/, error.message)
    assert_match(/publication journal .* must match BibTeX journal/, error.message)
    assert_match(/publication doi .* must match BibTeX doi/, error.message)
    assert_match(/publication pmid .* must match BibTeX pmid/, error.message)
  end

  def test_optional_publication_identifiers_may_be_omitted_when_bibtex_has_them
    build_complete_repository
    publication_path = File.join(@tmpdir, "_data/publications/paper1.yml")
    publication = File.read(publication_path)
                      .sub("doi: 10.0000/example", "doi: null")
                      .sub('pmid: "12345678"', "pmid: null")
    File.write(publication_path, publication)

    result = validate!

    assert_equal "paper1", result.approved_indexes.fetch("publications").fetch("paper1").fetch("publication_id")
  end

  def test_publication_metadata_matches_bibtex_macros_and_latex_text
    build_complete_repository
    write("_references/references.bib", <<~'BIB')
      @string{exampleJournal = {Example \& Journal}}
      @article{paper1,
        title = {A pediatric {ERAS} \& G{\"o}del paper},
        author = {Example, Author},
        journal = exampleJournal,
        year = {2026},
        doi = {10.0000/example},
        pmid = {12345678}
      }
    BIB
    publication_path = File.join(@tmpdir, "_data/publications/paper1.yml")
    publication = File.read(publication_path)
                      .sub("title: A pediatric ERAS paper", "title: A pediatric ERAS & Gödel paper")
                      .sub("journal: Example Journal", "journal: Example & Journal")
    File.write(publication_path, publication)

    result = validate!

    assert_equal "A pediatric ERAS & Gödel paper",
                 result.approved_indexes.fetch("publications").fetch("paper1").fetch("title")
  end

  def test_cite_and_reference_tags_preserve_first_authored_occurrence
    build_complete_repository
    append_second_bibliography_entry
    write("about/index-en.md", citation_page(<<~MARKDOWN))
      First {% cite paper1 secondPaper paper1 %}.
      Then {% reference secondPaper %} and finally {% cite paper1 %}.
    MARKDOWN

    result = validate!
    page = result.pages.find { |candidate| candidate.relative_path == "about/index-en.md" }

    assert_equal %w[paper1 secondPaper], page.citation_keys
    assert page.citation_keys.frozen?
    assert page.citation_keys.all?(&:frozen?)
    assert_equal page.citation_keys, result.citation_keys_by_path.fetch("about/index-en.md")
    assert result.citation_keys_by_path.frozen?
    assert result.citation_keys_by_path.keys.all?(&:frozen?)
  end

  def test_unresolved_markdown_citekey_fails
    build_complete_repository
    write("about/index-en.md", citation_page("Text {% cite missingKey %}.\n"))

    assert_validation_error(/cite tag citekey `missingKey` does not resolve exactly once/) { validate! }
  end

  def test_malformed_and_prohibited_citation_tag_forms_fail
    build_complete_repository
    write("about/index-en.md", citation_page(<<~MARKDOWN))
      {% cite %}
      {% reference paper1 anotherKey %}
      {% cite paper1 --file other %}
      {% cite bad,key %}
      {% cite paper1
      %}
    MARKDOWN

    error = assert_validation_error(/cite tag requires at least one BibTeX citekey/) { validate! }
    assert_match(/reference tag requires exactly one BibTeX citekey/, error.message)
    assert_match(/prohibited `--file` argument/, error.message)
    assert_match(/malformed BibTeX citekey `bad,key`/, error.message)
    assert_match(/cite tag must remain on one line/, error.message)
  end

  def test_citation_examples_inside_raw_or_comment_blocks_are_ignored
    build_complete_repository
    write("about/index-en.md", citation_page(<<~MARKDOWN))
      {% raw %}{% cite missingRaw %}{% endraw %}
      {% comment %}{% reference missingComment %}{% endcomment %}
      {% cite paper1 %}
    MARKDOWN

    result = validate!
    page = result.pages.find { |candidate| candidate.relative_path == "about/index-en.md" }
    assert_equal ["paper1"], page.citation_keys
  end

  private

  def citation_page(body)
    <<~MARKDOWN + body
      ---
      layout: page
      title: About
      description: A concise factual page description.
      permalink: /about/
      lang: en
      translation_key: about
      breadcrumbs:
        - title: Home
          permalink: /
        - title: About
          permalink: /about/
      toc: false
      ---
    MARKDOWN
  end

  def append_second_bibliography_entry
    path = File.join(@tmpdir, "_references/references.bib")
    second = <<~BIB

      @article{secondPaper,
        title = {A second paper},
        author = {Second, Author},
        journal = {Another Journal},
        year = {2025}
      }
    BIB
    File.write(path, File.read(path) + second)
  end

  def remove_bibliography_dependencies
    FileUtils.rm_f(File.join(@tmpdir, "_data/publications/paper1.yml"))

    guideline = File.join(@tmpdir, "_data/guidelines/guideline-1.yml")
    File.write(guideline, File.read(guideline).sub("publication_id: paper1", "publication_id: null"))

    protocol = File.join(@tmpdir, "_data/protocols/protocol-1.yml")
    File.write(protocol, File.read(protocol).sub("publication_id:\n  - paper1", "publication_id: []"))
  end
end
