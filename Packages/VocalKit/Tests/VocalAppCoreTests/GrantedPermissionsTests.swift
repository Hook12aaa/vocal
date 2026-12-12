import Testing
import VocalAppCore
import VocalCore

struct GrantedPermissionsTests {
    @Test func bothGrantedAtOnceAreToldMicThenTyping() {
        let granted = GrantedPermissions(mic: true, typing: true).newlyGranted(since: GrantedPermissions(mic: false, typing: false))
        #expect(granted == [.mic, .typing])
    }

    @Test func anAlreadyGrantedPermissionIsNotToldAgain() {
        let granted = GrantedPermissions(mic: true, typing: true).newlyGranted(since: GrantedPermissions(mic: true, typing: false))
        #expect(granted == [.typing])
    }

    @Test func aRevokedPermissionIsNotAGrant() {
        let granted = GrantedPermissions(mic: false, typing: true).newlyGranted(since: GrantedPermissions(mic: true, typing: true))
        #expect(granted == [])
    }
}
