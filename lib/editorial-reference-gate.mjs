/**
 * Conservative publication-workflow reference counter.
 *
 * This checks citation specificity and explicit review state only. It does not
 * verify the truth, authenticity, edition, rights or scholarly interpretation
 * of any cited material. Human review and the CMS verification fields remain
 * mandatory.
 *
 * @param {string[] | null | undefined} refs
 * @returns {number}
 */
export function usableReferenceCount(refs) {
  const pendingOrUnreviewed = /\b(?:placeholder|to be verified|specific edition|add during editorial review|pending|review|not yet|not independently|not checked|source audit|no direct verse|avoid inferred|reports require review)\b/i;
  const quranLocator = /\b(?:qur[’']?an|quran)\s+\d{1,3}\s*:\s*\d{1,3}(?:\s*[–-]\s*\d{1,3})?\b/i;
  const hadithLocator = /\b(?:riyad\s+as[- ]?salihin|sahih\s+al[- ]?bukhari|sahih\s+muslim|jami[ʿ'’]?\s+al[- ]?tirmidhi|sunan\s+[a-z'’ -]{2,40}|hadith|no\.?)\s*(?:no\.?\s*)?#?\s*\d{1,6}\b/i;
  const bibliographicLocator = /\b(?:vol(?:ume)?\.?\s*[ivxlcdm0-9]+[^.]{0,100}?\bpp?\.?\s*\d{1,4}(?:\s*[–-]\s*\d{1,4})?|[ivxlcdm]{1,5}\s*,\s*\d{1,4}(?:\s*,\s*\d{1,4})*)/i;

  function hasSpecificArticleUrl(reference) {
    const match = reference.match(/https:\/\/([^/\s?#]+)(\/[^\s?#]*)?/i);
    if (!match || !match[2]) return false;
    const host = match[1].toLowerCase();
    const pathname = match[2].replace(/[.,;)]*$/, '').replace(/\/+$/, '');
    if (!pathname) return false;
    if (host === 'sunnah.com' && /^\/(?:bukhari|muslim|riyadussalihin)$/i.test(pathname)) return false;
    if (host === 'quran.com' && pathname === '/') return false;
    const segments = pathname.split('/').filter(Boolean);
    return segments.length >= 2 || /:\d{1,6}$/.test(pathname) ||
      (host === 'islamansiklopedisi.org.tr' && segments.length === 1);
  }

  const unique = new Set();
  for (const raw of refs || []) {
    if (typeof raw !== 'string') continue;
    const reference = raw.trim();
    if (!reference || pendingOrUnreviewed.test(reference)) continue;
    if (quranLocator.test(reference) || hadithLocator.test(reference) ||
        bibliographicLocator.test(reference) || hasSpecificArticleUrl(reference)) {
      unique.add(reference.toLocaleLowerCase('en'));
    }
  }
  return unique.size;
}


/**
 * Fail-closed authorization for editorial review and verification transitions.
 * Existing review states may be preserved by non-reviewers only when scholarly
 * content is unchanged. New/revised review states require a reviewer account
 * and authenticated email; verified_by is never taken from free-form text.
 */
export function verificationAuthorization({
  role,
  requestedStatus,
  currentStatus,
  authenticatedEmail,
  contentChanged = false,
}) {
  if (requestedStatus === 'unverified') {
    return { allowed: true, preserveExisting: false, verifiedBy: null, reason: null };
  }

  if (role !== 'reviewer' && currentStatus === requestedStatus && !contentChanged) {
    return { allowed: true, preserveExisting: true, verifiedBy: null, reason: null };
  }

  if (role !== 'reviewer') {
    return {
      allowed: false,
      preserveExisting: false,
      verifiedBy: null,
      reason: 'Only an active account assigned the reviewer role may add or renew a reviewed or verified status. Non-reviewer edits may preserve an existing status only when scholarly content is unchanged.',
    };
  }

  const identity = typeof authenticatedEmail === 'string'
    ? authenticatedEmail.trim().toLowerCase()
    : '';
  if (!identity || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(identity)) {
    return {
      allowed: false,
      preserveExisting: false,
      verifiedBy: null,
      reason: 'A signed-in reviewer email is required to record an editorial review.',
    };
  }

  return {
    allowed: true,
    preserveExisting: false,
    verifiedBy: requestedStatus === 'verified' ? identity : null,
    reason: null,
  };
}

/**
 * Detect changes to fields that can alter an article's scholarly meaning or
 * supporting references. Display/administrative metadata is intentionally omitted.
 */
export function hasArticleContentChanged(previous, next) {
  const fields = ['title', 'slug', 'summary', 'category_id', 'content', 'arabic_text', 'reference_texts'];
  const serialize = (value) => JSON.stringify(value === undefined ? null : value);
  return fields.some((field) => serialize(previous?.[field]) !== serialize(next?.[field]));
}
