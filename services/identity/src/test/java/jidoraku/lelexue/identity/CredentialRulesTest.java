package jidoraku.lelexue.identity;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class CredentialRulesTest {

    @Test
    void parentLoginNameNeedsSixToTwentyAndAtLeastOneLetter() {
        assertTrue(CredentialRules.isParentLoginName("abc123"));
        assertTrue(CredentialRules.isParentLoginName("a2345678901234567890"));
        assertFalse(CredentialRules.isParentLoginName("abc12"));
        assertFalse(CredentialRules.isParentLoginName("a23456789012345678901"));
        assertFalse(CredentialRules.isParentLoginName("123456"));
        assertFalse(CredentialRules.isParentLoginName("Abc123"));
        assertFalse(CredentialRules.isParentLoginName("abc-12"));
        assertFalse(CredentialRules.isParentLoginName(null));
    }

    @Test
    void studentLoginNameKeepsFourToSixteen() {
        assertTrue(CredentialRules.isStudentLoginName("stu1"));
        assertTrue(CredentialRules.isStudentLoginName("1234567890123456"));
        assertFalse(CredentialRules.isStudentLoginName("stu"));
        assertFalse(CredentialRules.isStudentLoginName("12345678901234567"));
        assertFalse(CredentialRules.isStudentLoginName("Stu1"));
        assertFalse(CredentialRules.isStudentLoginName(null));
    }

    @Test
    void passwordNeedsEightToThirtyTwoAndMustDifferFromLoginName() {
        assertFalse(CredentialRules.isValidPassword("1234567", "kid01"));
        assertTrue(CredentialRules.isValidPassword("12345678", "kid01"));
        assertTrue(CredentialRules.isValidPassword("a".repeat(32), "kid01"));
        assertFalse(CredentialRules.isValidPassword("a".repeat(33), "kid01"));
        assertFalse(CredentialRules.isValidPassword("samename1", "samename1"));
        assertFalse(CredentialRules.isValidPassword(null, "kid01"));
    }
}
