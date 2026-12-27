package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Path;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Set;
import org.junit.jupiter.api.Test;

class FilmUrlSignerTest {
    static final String P = "ma/ma-u1-clip-01-f7677482-v4.mp4";
    static final Clock CLOCK = Clock.fixed(Instant.ofEpochSecond(1_000_000), ZoneOffset.UTC);

    FilmUrlSigner signer(String secret, long ttl) {
        return new FilmUrlSigner(Set.of(P), secret, ttl, "https://films.example.com/", CLOCK);
    }

    @Test
    void validPathSignatureVerifiable() {
        var r = signer("s3cret", 3600).sign(P);
        assertEquals(200, r.status());
        assertTrue(r.body().contains("\"expiresAt\":1003600"));
        assertEquals(FilmUrlSigner.signature("s3cret", P, 1003600), signature(r.body()));
        assertTrue(r.body().contains("https://films.example.com/" + P + "?exp=1003600&sig="));
    }

    @Test
    void invalidPaths404() {
        var s = signer("k", 60);
        for (String p : new String[] {null, "", "ma/other.mp4", "../etc/passwd", "ma/../x.mp4",
                "https://evil.com/a.mp4", "/ma/a.mp4", P + "?x=1"}) {
            assertEquals(404, s.sign(p).status(), String.valueOf(p));
        }
    }

    @Test
    void noSecret503() {
        assertEquals(503, signer("", 60).sign(P).status());
    }

    @Test
    void expiryFollowsTtl() {
        assertTrue(signer("k", 120).sign(P).body().contains("\"expiresAt\":1000120"));
    }

    @Test
    void responseDoesNotLeakSecret() {
        assertFalse(signer("s3cret-xyz", 60).sign(P).body().contains("s3cret-xyz"));
    }

    @Test
    void realManifestsLoad() throws Exception {
        Set<String> a = FilmUrlSigner.loadAllowed(Path.of("../../docs/data"));
        assertTrue(a.contains(P));
        assertTrue(a.stream().allMatch(FilmUrlSigner::isSafePath));
    }

    private static String signature(String body) {
        int i = body.indexOf("sig=");
        return body.substring(i + 4, body.indexOf('"', i));
    }
}
