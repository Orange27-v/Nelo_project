import React from 'react';
import type { Metadata } from 'next';
import { Info, ShieldCheck } from 'lucide-react';
import LegalPage from '@/components/LegalPage';

export const metadata: Metadata = {
  title: 'Terms & Conditions',
  description:
    'The terms governing participation on Nelo, including the retention rules that decide when a reward clears or is forfeited.',
  alternates: { canonical: '/terms' },
};

/**
 * Terms & Conditions.
 * Text is Parts 1-18 of nelo/assets/legal/term_policies_conditions.md, verbatim.
 */
export default function TermsPage(): React.JSX.Element {
  return (
    <LegalPage
      eyebrow="Legal handbook · Version 1.1"
      title="Terms & Conditions and Governance Rules"
      meta={[
        'Governing law: Federal Republic of Nigeria',
        'Effective on release',
        'Retention rules R1-R9',
      ]}
    >
      <div>
          {/* Document Preamble */}
          <div className="legal-note">
            <div className="flex items-center gap-2 text-eyebrow uppercase text-brand-ink">
              <Info className="h-4 w-4" aria-hidden="true" />
              <span>Legal Preamble</span>
            </div>
            <p>
              These Terms and Conditions (&quot;Terms&quot;) constitute a legally binding agreement between you (&quot;User&quot;, &quot;Business&quot;, &quot;you&quot;, or &quot;your&quot;) and Nelo (&quot;Nelo&quot;, &quot;we&quot;, &quot;our&quot;, or &quot;us&quot;). By creating an account, accessing, browsing, or using any part of the Platform, you acknowledge that you have read, understood, and agreed to be bound by these Terms, our Privacy Policy, and all other policies that form part of the Nelo Legal Handbook.
            </p>
          </div>

            {/* PART 1: DEFINITIONS */}
            <section>
              <h2>
                PART 1 — DEFINITIONS
              </h2>
              <p>
                The following definitions apply throughout this Legal Handbook and govern all interactions on the Nelo Platform:
              </p>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-xs sm:text-sm">
                <div className="legal-note">
                  <h3 className="text-ink">1.1 Nelo</h3>
                  <p>
                    &quot;Nelo&quot;, &quot;we&quot;, &quot;our&quot;, or &quot;us&quot; refers to the Nelo platform, including mobile applications, website, business dashboard, APIs, and related online services.
                  </p>
                </div>

                <div className="legal-note">
                  <h3 className="text-ink">1.2 User</h3>
                  <p>
                    An individual who creates a personal account on Nelo to discover businesses, participate in mutual contact syncing, receive rewards, and engage with content.
                  </p>
                </div>

                <div className="legal-note">
                  <h3 className="text-ink">1.3 Business</h3>
                  <p>
                    Any legally recognised organisation, registered business name, sole proprietor, or corporate entity using Nelo to connect with Users for relationship-building.
                  </p>
                </div>

                <div className="legal-note">
                  <h3 className="text-ink">1.4 Mutual Sync</h3>
                  <p>
                    Occurs when a User and Business mutually accept a connection request and complete all verification requirements established by Nelo.
                  </p>
                </div>

                <div className="legal-note">
                  <h3 className="text-ink">1.5 Reward</h3>
                  <p>
                    An incentive paid by Nelo on behalf of Businesses after a successful Mutual Sync has been verified and retained for the Verification Period.
                  </p>
                </div>

                <div className="legal-note">
                  <h3 className="text-ink">1.6 Pending Earnings</h3>
                  <p>
                    Rewards provisionally credited to a User&apos;s account subject to the successful completion of the 5-day clearance window.
                  </p>
                </div>

                <div className="legal-note">
                  <h3 className="text-ink">1.7 Cleared Earnings</h3>
                  <p>
                    Rewards that have completed the 5-day Verification Period without disconnection or forfeiture, becoming available for immediate bank withdrawal.
                  </p>
                </div>

                <div className="legal-note">
                  <h3 className="text-ink">1.8 Clearance Window</h3>
                  <p>
                    The mandatory 5-day continuous retention period (`kEarningsClearanceDays = 5`) required before Pending Earnings convert to Cleared Earnings.
                  </p>
                </div>
              </div>
            </section>

            {/* PART 2 & 3: USER & BUSINESS AGREEMENTS */}
            <section>
              <h2>
                PART 2 &amp; 3 — USER &amp; BUSINESS AGREEMENT
              </h2>
              
              <div>
                <h3>2.1 Eligibility &amp; Account Security</h3>
                <p>
                  To use Nelo, you must be at least 18 years of age (or the legal age of majority in your jurisdiction) and possess full legal capacity to enter into binding contracts. You agree to provide accurate, current, and complete registration information during account setup and keep your mobile phone number verified via OTP SMS check.
                </p>

                <h3>2.2 Permission-Based Relationship Model</h3>
                <p>
                  Businesses pay to build permission-based relationships with users who voluntarily choose to connect. Nelo does not buy or sell contact lists. Users grant revocable permission to connect, and rewards are earned strictly for participation that lasts.
                </p>
              </div>
            </section>

            {/* PART 5: REWARDS & RETENTION RULES (R1 - R9) */}
            <section>
              <h2>
                PART 5 — REWARDS &amp; RETENTION POLICY (SECTION 5.6 &amp; RULES R1–R9)
              </h2>

              <div className="legal-note-brand">
                <div className="flex items-center gap-2">
                  <ShieldCheck className="h-5 w-5 text-brand-ink" aria-hidden="true" />
                  <h3 className="font-extrabold text-base">Core Retention Rule (Section 5.6)</h3>
                </div>
                <p className="text-xs sm:text-sm leading-relaxed font-semibold">
                  &quot;A reward is earned by a connection that holds, not by a contact that is handed over.&quot; The reward amount is ₦25 per retained connection (`kSyncRewardAmount = 25`), subject to a 5-day clearance window (`kEarningsClearanceDays = 5`).
                </p>
              </div>

              <div>
                <h3>
                  Official Retention Governance Rules R1 – R9:
                </h3>

                <ul>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R1 (Clearance Window Initiation):</strong> Confirming a Mutual Sync credits ₦0.00 to Cleared Earnings immediately; it places ₦25 in Pending Earnings and opens a 5-day clearance window.
                  </li>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R2 (Customer Forfeiture):</strong> If a customer unsyncs, blocks, or fails verification within the 5-day clearance window, the pending ₦25 reward is forfeited immediately.
                  </li>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R3 (Business Disconnection):</strong> If a Business initiates disconnection or deletes its account during the clearance window, the customer does NOT forfeit the pending reward; the reward clears normally at the end of day 5.
                  </li>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R4 (Permanent Clearance):</strong> Once earnings clear after 5 full days, they are permanent and can never be clawed back or retroactively debited.
                  </li>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R5 (One Reward Per Business):</strong> A customer can earn at most one reward per business across all time. Re-syncing after an unsync opens zero pending rewards.
                  </li>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R6 (Pre-Action Warning):</strong> Pre-action confirmation dialogs display the exact forfeit amount (e.g. &quot;Unsyncing will forfeit ₦25 pending reward&quot;) before execution.
                  </li>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R7 (Customer-Initiated Consent):</strong> Only customer-side consented connections earn rewards; business-side syncing opens no rewards.
                  </li>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R8 (Commercial Pricing):</strong> Businesses pay ₦36 per connection (₦25 customer share + ₦11 platform fee). If forfeited by customer, no customer reward is paid and business is not charged the ₦25 customer share.
                  </li>
                  <li className="legal-note">
                    <strong className="text-ink">Rule R9 (Zero Debt Principle):</strong> User reward balances can never fall below ₦0.00.
                  </li>
                </ul>
              </div>
            </section>

            {/* PART 6 & 7: WALLET, WITHDRAWAL & FRAUD PREVENTION */}
            <section>
              <h2>
                PART 6 &amp; 7 — WALLET, WITHDRAWAL &amp; FRAUD PREVENTION
              </h2>

              <p>
                Cleared earnings in your Nelo Wallet are eligible for instant bank transfer to verified Nigerian commercial bank accounts registered in your verified legal name. Nelo reserves the right to hold or cancel payouts where suspicious activity, account farming, or automated bot usage is detected.
              </p>
            </section>

            {/* PART 17 & 18: DISPUTE RESOLUTION & GOVERNING LAW */}
            <section>
              <h2>
                PART 17 &amp; 18 — DISPUTE RESOLUTION &amp; GOVERNING LAW
              </h2>

              <p>
                These Terms and Conditions shall be governed by and construed in accordance with the laws of the Federal Republic of Nigeria. Any dispute arising out of or in connection with these Terms shall first be submitted to good-faith negotiation through Nelo Legal Support. If unresolved within 30 days, the dispute shall be resolved through binding arbitration in Lagos, Nigeria.
              </p>
            </section>

      </div>
    </LegalPage>
  );
}
