import XCTest

@testable import HuddleEyeCore

final class HuddleTileParserTests: XCTestCase {
  func test_본인_타일에서_사용자ID와_이름을_읽는다() {
    let p = HuddleTileParser.participant(
      domIdentifier: "huddle-grid-gridcell-self_U01ABCDE2FG",
      description: "홍길동(개발)의 프로필 보기"
    )
    XCTAssertEqual(p, Participant(id: "U01ABCDE2FG", name: "홍길동(개발)"))
  }

  func test_self가_없는_타일에서도_사용자ID를_읽는다() {
    let p = HuddleTileParser.participant(
      domIdentifier: "huddle-grid-gridcell-U0ABCDEFGH1",
      description: "팀원의 프로필 보기"
    )
    XCTAssertEqual(p, Participant(id: "U0ABCDEFGH1", name: "팀원"))
  }

  func test_설명에_접미사가_없으면_원문을_이름으로_쓴다() {
    let p = HuddleTileParser.participant(
      domIdentifier: "huddle-grid-gridcell-U0ABCDEFGH1",
      description: "View profile"
    )
    XCTAssertEqual(p, Participant(id: "U0ABCDEFGH1", name: "View profile"))
  }

  func test_식별자에_사용자ID가_없으면_이름을_ID로_쓴다() {
    let p = HuddleTileParser.participant(domIdentifier: "huddle-grid-gridcell", description: "팀원의 프로필 보기")
    XCTAssertEqual(p, Participant(id: "팀원", name: "팀원"))
  }

  func test_설명이_없으면_사용자ID를_이름으로_쓴다() {
    let p = HuddleTileParser.participant(domIdentifier: "huddle-grid-gridcell-U0ABCDEFGH1", description: nil)
    XCTAssertEqual(p, Participant(id: "U0ABCDEFGH1", name: "U0ABCDEFGH1"))
  }

  func test_식별자와_설명이_모두_없으면_nil() {
    XCTAssertNil(HuddleTileParser.participant(domIdentifier: nil, description: nil))
    XCTAssertNil(HuddleTileParser.participant(domIdentifier: "", description: ""))
  }
}

final class HuddleTileParserEnglishTests: XCTestCase {
  func test_영어_틀에서_이름을_뗀다() {
    let p = HuddleTileParser.participant(
      domIdentifier: "huddle-grid-gridcell-U0ABCDEFGH1",
      description: "View Jane Doe’s profile"
    )
    XCTAssertEqual(p, Participant(id: "U0ABCDEFGH1", name: "Jane Doe"))
  }

  func test_영어_틀은_곧은_따옴표도_뗀다() {
    XCTAssertEqual(HuddleTileParser.displayName(from: "View Jane Doe's profile"), "Jane Doe")
  }

  func test_영어_틀에서_이름이_비면_원문을_쓴다() {
    XCTAssertEqual(HuddleTileParser.displayName(from: "View ’s profile"), "View ’s profile")
  }

  func test_한국어_틀은_그대로_뗀다() {
    XCTAssertEqual(HuddleTileParser.displayName(from: "Jane의 프로필 보기"), "Jane")
  }
}
