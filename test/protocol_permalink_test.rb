# frozen_string_literal: true

require_relative "test_helper"

class ProtocolPermalinkTest < Minitest::Test
  def test_builds_from_ordered_institutions_specialty_and_protocol_name
    permalink = ErasSite::ProtocolPermalink.build(
      institution_names: ["ACH", "SickKids"],
      specialty: "Pediatric & Adolescent Gynecology",
      protocol_name: "Laparotomy / Laparoscopic Cases"
    )

    assert_equal(
      "/protocols/ach-sickkids-pediatric-adolescent-gynecology-laparotomy-laparoscopic-cases/",
      permalink
    )
  end

  def test_uses_multicenter_slug_for_three_or_more_institutions
    permalink = ErasSite::ProtocolPermalink.build(
      institution_names: ["CHCO", "Lurie Children's", "Cincinnati Children's"],
      specialty: "Pediatric Urology",
      protocol_name: "PURSUE: Lower Urinary Tract Reconstruction"
    )

    assert_equal(
      "/protocols/multicenter-pediatric-urology-pursue-lower-urinary-tract-reconstruction/",
      permalink
    )
  end

  def test_normalizes_decomposable_unicode_to_ascii
    permalink = ErasSite::ProtocolPermalink.build(
      institution_names: ["Hôpital Örebro"],
      specialty: "Pédiatric Surgery",
      protocol_name: "Early Recovery"
    )

    assert_equal(
      "/protocols/hopital-orebro-pediatric-surgery-early-recovery/",
      permalink
    )
  end

  def test_rejects_blank_components
    assert_nil(
      ErasSite::ProtocolPermalink.build(
        institution_names: ["CHCO"],
        specialty: " ",
        protocol_name: "Pectus"
      )
    )
    assert_nil(
      ErasSite::ProtocolPermalink.build(
        institution_names: [],
        specialty: "Pediatric Surgery",
        protocol_name: "Pectus"
      )
    )
  end
end
