# frozen_string_literal: true

require_relative "../test_helper"
require_relative "fixture_repository"

class ImageValidationTest < Minitest::Test
  include FixtureRepository

  def test_image_extensions_must_match_file_magic
    build_complete_repository
    contributor = File.join(@tmpdir, "_data/contributors/contributor-2.yml")
    File.write(contributor, File.read(contributor).sub("leader.png", "leader.jpg"))
    write("assets/images/contributors/leader.jpg", png_bytes(960, 720))

    assert_validation_error(/extension declares jpeg but file bytes are png/) { validate! }
  end

  def test_unrecognized_profile_image_bytes_fail
    build_complete_repository
    write("assets/images/contributors/reviewer.png", "not-an-image")

    assert_validation_error(/profile_image_path is not a recognized image file/) { validate! }
  end

  def test_institution_logo_magic_must_match_its_extension
    build_complete_repository
    write("assets/images/institutions/example.svg", png_bytes(400, 300))

    assert_validation_error(/logo_path extension declares svg but file bytes are png/) { validate! }
  end

  def test_malformed_svg_logo_fails_image_validation
    build_complete_repository
    write("assets/images/institutions/example.svg", "<svg><g>")

    assert_validation_error(/logo_path is not a recognized image file/) { validate! }
  end

  def test_institution_mark_magic_must_match_its_extension
    build_complete_repository
    write("assets/images/institutions/example-mark.svg", png_bytes(400, 300))

    assert_validation_error(/logo_mark_path extension declares svg but file bytes are png/) { validate! }
  end

  def test_institution_svg_rejects_scripts_and_event_handlers
    build_complete_repository
    write(
      "assets/images/institutions/example.svg",
      '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script><path onclick="alert(2)" d="M0 0"/></svg>'
    )

    assert_validation_error(/logo_path SVG contains executable, external, or raster content/) { validate! }
  end

  def test_institution_svg_rejects_external_and_embedded_raster_images
    build_complete_repository
    write(
      "assets/images/institutions/example.svg",
      '<svg xmlns="http://www.w3.org/2000/svg"><image href="data:image/png;base64,AAAA"/></svg>'
    )

    assert_validation_error(/logo_path SVG contains executable, external, or raster content/) { validate! }
  end

  def test_institution_svg_allows_local_gradient_references
    build_complete_repository
    write(
      "assets/images/institutions/example.svg",
      '<svg xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="g"/></defs><path style="fill:url(#g)" d="M0 0"/></svg>'
    )

    validate!
  end

  def test_current_leader_portrait_requires_exact_four_by_three_ratio
    build_complete_repository
    write("assets/images/contributors/leader.png", png_bytes(960, 800))

    assert_validation_error(/current-leader portrait must have an exact 4:3 aspect ratio/) { validate! }
  end

  def test_current_leader_portrait_requires_minimum_dimensions
    build_complete_repository
    write("assets/images/contributors/leader.png", png_bytes(800, 600))

    assert_validation_error(/current-leader portrait must be at least 960x720 pixels/) { validate! }
  end

  def test_jpeg_dimensions_are_read_from_start_of_frame_header
    jpeg = [
      0xFF, 0xD8, 0xFF, 0xC0, 0x00, 0x11, 0x08,
      0x02, 0xD0, 0x03, 0xC0, 0x03, 0x01, 0x22,
      0x00, 0x02, 0x11, 0x01, 0x03, 0x11, 0x01,
      0xFF, 0xD9
    ].pack("C*")
    path = write("portrait.jpg", jpeg)

    info = ErasSite::ImageInspector.inspect(path)
    assert_equal :jpeg, info.format
    assert_equal [960, 720], [info.width, info.height]
  end

  def test_webp_extended_header_dimensions_are_supported
    width = 960
    height = 720
    dimensions = "\x00\x00\x00\x00".b + little_endian_24(width - 1) + little_endian_24(height - 1)
    webp = "RIFF".b + [22].pack("V") + "WEBPVP8X".b + [10].pack("V") + dimensions
    path = write("portrait.webp", webp)

    info = ErasSite::ImageInspector.inspect(path)
    assert_equal :webp, info.format
    assert_equal [width, height], [info.width, info.height]
  end

  private

  def little_endian_24(value)
    [value & 0xFF, (value >> 8) & 0xFF, (value >> 16) & 0xFF].pack("C3")
  end
end
