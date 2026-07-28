# frozen_string_literal: true

require "rexml/document"

module ErasSite
  ImageInfo = Struct.new(:format, :width, :height, keyword_init: true) do
    def bitmap?
      %i[jpeg png webp].include?(format)
    end
  end

  # Reads only the bounded headers needed to identify repository image assets
  # and obtain intrinsic bitmap dimensions. Validation never invokes an image
  # decoder, shell command, or network service.
  module ImageInspector
    module_function

    PNG_SIGNATURE = "\x89PNG\r\n\x1A\n".b.freeze
    JPEG_START = "\xFF\xD8".b.freeze
    WEBP_RIFF = "RIFF".b.freeze
    WEBP_TYPE = "WEBP".b.freeze
    MAX_HEADER_BYTES = 1_048_576
    FORBIDDEN_SVG_ELEMENTS = %w[embed foreignObject iframe image object script].freeze
    FORBIDDEN_CSS_PATTERNS = [
      /@import/i,
      /expression\s*\(/i,
      /javascript\s*:/i,
      /data\s*:/i
    ].freeze
    JPEG_START_OF_FRAME = [
      0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7,
      0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF
    ].freeze

    EXTENSION_FORMATS = {
      ".jpg" => :jpeg,
      ".jpeg" => :jpeg,
      ".png" => :png,
      ".webp" => :webp,
      ".svg" => :svg
    }.freeze

    def inspect(path)
      bytes = File.binread(path, MAX_HEADER_BYTES)
      return inspect_png(bytes) if bytes.start_with?(PNG_SIGNATURE)
      return inspect_jpeg(bytes) if bytes.start_with?(JPEG_START)
      return inspect_webp(bytes) if webp?(bytes)
      return inspect_svg(bytes) if svg?(bytes)

      ImageInfo.new(format: :unknown)
    rescue Errno::ENOENT, Errno::EACCES, IOError
      ImageInfo.new(format: :unknown)
    end

    def expected_format(path)
      EXTENSION_FORMATS[File.extname(path.to_s).downcase]
    end

    def inspect_png(bytes)
      return ImageInfo.new(format: :png) unless bytes.bytesize >= 24 && bytes.byteslice(12, 4) == "IHDR"

      width, height = bytes.byteslice(16, 8).unpack("NN")
      return ImageInfo.new(format: :png) unless positive_dimensions?(width, height)

      ImageInfo.new(format: :png, width: width, height: height)
    end

    def inspect_jpeg(bytes)
      offset = 2
      while offset < bytes.bytesize
        return ImageInfo.new(format: :jpeg) unless bytes.getbyte(offset) == 0xFF

        offset += 1 while offset < bytes.bytesize && bytes.getbyte(offset) == 0xFF
        return ImageInfo.new(format: :jpeg) if offset >= bytes.bytesize

        marker = bytes.getbyte(offset)
        offset += 1
        next if marker == 0x01 || marker.between?(0xD0, 0xD9)
        return ImageInfo.new(format: :jpeg) if offset + 2 > bytes.bytesize

        length = bytes.byteslice(offset, 2).unpack1("n")
        return ImageInfo.new(format: :jpeg) if length < 2 || offset + length > bytes.bytesize

        if JPEG_START_OF_FRAME.include?(marker)
          return ImageInfo.new(format: :jpeg) if length < 7

          height, width = bytes.byteslice(offset + 3, 4).unpack("nn")
          return ImageInfo.new(format: :jpeg) unless positive_dimensions?(width, height)

          return ImageInfo.new(format: :jpeg, width: width, height: height)
        end
        offset += length
      end
      ImageInfo.new(format: :jpeg)
    end

    def inspect_webp(bytes)
      offset = 12
      while offset + 8 <= bytes.bytesize
        chunk_type = bytes.byteslice(offset, 4)
        chunk_size = bytes.byteslice(offset + 4, 4).unpack1("V")
        data_offset = offset + 8
        return ImageInfo.new(format: :webp) if data_offset + chunk_size > bytes.bytesize

        dimensions = webp_dimensions(bytes, chunk_type, data_offset, chunk_size)
        if dimensions
          width, height = dimensions
          return ImageInfo.new(format: :webp, width: width, height: height) if positive_dimensions?(width, height)
          return ImageInfo.new(format: :webp)
        end
        offset = data_offset + chunk_size + (chunk_size.odd? ? 1 : 0)
      end
      ImageInfo.new(format: :webp)
    end

    def webp_dimensions(bytes, chunk_type, offset, size)
      case chunk_type
      when "VP8X"
        return unless size >= 10
        [little_endian_24(bytes, offset + 4) + 1, little_endian_24(bytes, offset + 7) + 1]
      when "VP8L"
        return unless size >= 5 && bytes.getbyte(offset) == 0x2F
        bits = bytes.byteslice(offset + 1, 4).unpack1("V")
        [(bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1]
      when "VP8 "
        return unless size >= 10 && bytes.byteslice(offset + 3, 3) == "\x9D\x01\x2A".b
        width, height = bytes.byteslice(offset + 6, 4).unpack("vv")
        [width & 0x3FFF, height & 0x3FFF]
      end
    end

    def inspect_svg(bytes)
      text = bytes.dup.force_encoding(Encoding::UTF_8)
      format = text.valid_encoding? ? :svg : :unknown
      ImageInfo.new(format: format)
    end

    def svg?(bytes)
      text = bytes.dup.force_encoding(Encoding::UTF_8)
      return false unless text.valid_encoding?

      root = REXML::Document.new(text).root
      root && root.name == "svg"
    rescue REXML::ParseException
      false
    end

    def safe_svg?(path)
      text = File.binread(path, MAX_HEADER_BYTES).force_encoding(Encoding::UTF_8)
      return false unless text.valid_encoding?
      return false if text.match?(/<!DOCTYPE|<\?xml-stylesheet/i)

      document = REXML::Document.new(text)
      root = document.root
      return false unless root && root.name == "svg"

      safe_svg_element?(root)
    rescue Errno::ENOENT, Errno::EACCES, IOError, REXML::ParseException
      false
    end

    def safe_svg_element?(element)
      return false if FORBIDDEN_SVG_ELEMENTS.include?(element.name)

      element.attributes.each_attribute do |attribute|
        name = attribute.expanded_name
        value = attribute.value.to_s
        return false if name.match?(/\Aon/i)
        return false if name.match?(/(?:\A|:)href\z/i) && !value.start_with?("#")
        return false if name == "style" && unsafe_svg_css?(value)
      end

      return false if element.name == "style" && unsafe_svg_css?(element.texts.join)

      element.elements.all? { |child| safe_svg_element?(child) }
    end

    def unsafe_svg_css?(value)
      return true if FORBIDDEN_CSS_PATTERNS.any? { |pattern| value.match?(pattern) }

      value.scan(/url\(\s*(['"]?)(.*?)\1\s*\)/i).any? do |_quote, target|
        !target.start_with?("#")
      end
    end

    def webp?(bytes)
      bytes.bytesize >= 12 && bytes.byteslice(0, 4) == WEBP_RIFF && bytes.byteslice(8, 4) == WEBP_TYPE
    end

    def little_endian_24(bytes, offset)
      bytes.getbyte(offset) | (bytes.getbyte(offset + 1) << 8) | (bytes.getbyte(offset + 2) << 16)
    end

    def positive_dimensions?(width, height)
      width.is_a?(Integer) && width.positive? && height.is_a?(Integer) && height.positive?
    end
  end
end
