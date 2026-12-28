import Foundation

#if DEBUG
nonisolated extension MockCoachFixtures {
    /// The photos a coach of the mock world holds: drawn court scenes, two coaches in three with three to six of
    /// them and the third with none, so a page with a cover and a page without are both there. The caller's own
    /// coach starts without any.
    static func drawnPhotos(of coachID: String, place: Int) -> [CoachPhoto] {
        guard place % 3 != 2 else { return [] }
        return (0..<(3 + place % 4)).map { index in
            let scene = MockPhotoStore.fixtureScene(index + place, of: coachID)
            return CoachPhoto(id: "scene-\(index)",
                              url: scene.url,
                              thumbUrl: scene.thumbUrl,
                              width: drawnPhotoSide,
                              height: drawnPhotoSide)
        }
    }

    private static let drawnPhotoSide = 512
}
#endif
