import Testing
import VocalCore

@Test func countsWords() { #expect(wordCount("Hey Sam, can we  move\n it?") == 6) }
@Test func emptyIsZero() { #expect(wordCount("  \n") == 0) }
