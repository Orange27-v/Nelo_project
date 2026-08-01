import React from 'react';
import type { Metadata } from 'next';
import { ShieldCheck } from 'lucide-react';
import LegalPage from '@/components/LegalPage';

export const metadata: Metadata = {
  title: 'Privacy Policy',
  description:
    'How Nelo collects, uses and protects personal information, and the choices available to you.',
  alternates: { canonical: '/privacy' },
};

/**
 * Privacy Policy.
 * Text is Section 11 of nelo/assets/legal/term_policies_conditions.md, verbatim.
 */
export default function PrivacyPage(): React.JSX.Element {
  return (
    <LegalPage
      eyebrow="Section 11 · Legal handbook"
      title="Privacy Policy"
      meta={[
        'Version 1.1',
        'Effective on release',
        'Nigeria Data Protection Act (NDPA) compliant',
      ]}
    >
      <div>
            <div className="legal-note">
              <p>
                Nelo (&quot;Nelo&quot;, &quot;we&quot;, &quot;our&quot;, or &quot;us&quot;) is committed to protecting your privacy and handling your personal information responsibly. This Privacy Policy explains what information we collect, how we use it, how we protect it, and the choices available to you.
              </p>
              <p>
                This Privacy Policy applies to every User, Business, visitor, and any other person who accesses or uses the Nelo Platform.
              </p>
              <p>
                By creating an account or using Nelo, you acknowledge that you have read and understood this Privacy Policy.
              </p>
            </div>

            {/* Section 11.1 */}
            <section>
              <h2>
                11.1 Our Commitment
              </h2>
              <p>
                Privacy is fundamental to the trust placed in Nelo.
              </p>
              <p>
                We are committed to processing personal information lawfully, fairly, transparently, and securely in accordance with applicable data protection laws, including the Nigeria Data Protection Act (NDPA), and any other applicable privacy legislation.
              </p>
            </section>

            {/* Section 11.2 */}
            <section>
              <h2>
                11.2 Information We Collect
              </h2>
              <p>
                Depending on how you use Nelo, we may collect the following information.
              </p>

              <div className="legal-note">
                <div>
                  <h3>Personal Information</h3>
                  <ul>
                    <li>Full name</li>
                    <li>Email address</li>
                    <li>Mobile number</li>
                    <li>WhatsApp number</li>
                    <li>Date of birth</li>
                    <li>Profile photograph</li>
                    <li>Gender (where provided)</li>
                    <li>Country, State, City or Local Government Area</li>
                  </ul>
                </div>

                <div>
                  <h3>Business Information</h3>
                  <p>For Business accounts we may collect:</p>
                  <ul>
                    <li>Business name &amp; Business registration number</li>
                    <li>Industry &amp; Business address</li>
                    <li>Business phone number &amp; Business email</li>
                    <li>Business logo &amp; Business description</li>
                    <li>Business verification documents</li>
                  </ul>
                </div>

                <div>
                  <h3>Identity Verification Information</h3>
                  <p>Where verification is required, we may collect:</p>
                  <ul>
                    <li>Government-issued identification &amp; Selfie verification</li>
                    <li>Proof of address &amp; CAC documents</li>
                    <li>Tax identification information &amp; other required documents</li>
                  </ul>
                </div>

                <div>
                  <h3>Financial Information</h3>
                  <ul>
                    <li>Bank account information &amp; Transaction records</li>
                    <li>Withdrawal requests &amp; Deposit records</li>
                    <li>Campaign funding history &amp; Payment processor transaction references</li>
                  </ul>
                  <p className="legal-note-brand">
                    Nelo does not store your debit or credit card details. Card payments are processed by authorised third-party payment providers.
                  </p>
                </div>

                <div>
                  <h3>Device Information</h3>
                  <ul>
                    <li>Device type &amp; Operating system</li>
                    <li>Device identifiers &amp; App version</li>
                    <li>IP address, Language settings, Time zone &amp; Crash reports</li>
                  </ul>
                </div>

                <div>
                  <h3>Usage Information</h3>
                  <ul>
                    <li>Login history &amp; Business searches</li>
                    <li>Story views &amp; Campaign participation</li>
                    <li>Mutual Sync activity &amp; Reward history</li>
                    <li>Feature usage, Session duration &amp; Referral activity</li>
                  </ul>
                </div>

                <div>
                  <h3>Communication Information</h3>
                  <p>
                    Where communication features are available, we may collect customer support enquiries, feedback, abuse reports, notification preferences, and messaging metadata where permitted by law. Nelo does not routinely access private conversations occurring outside the Platform.
                  </p>
                </div>
              </div>
            </section>

            {/* Section 11.3 */}
            <section>
              <h2>
                11.3 How We Collect Information
              </h2>
              <p>Information may be collected:</p>
              <ul>
                <li>directly from you;</li>
                <li>automatically through the Platform;</li>
                <li>through payment providers;</li>
                <li>through verification providers;</li>
                <li>through security systems;</li>
                <li>through customer support interactions;</li>
                <li>through lawful third-party integrations.</li>
              </ul>
            </section>

            {/* Section 11.4 */}
            <section>
              <h2>
                11.4 Why We Use Your Information
              </h2>
              <p>We use personal information to:</p>
              <ul>
                <li>create and manage accounts;</li>
                <li>verify identities;</li>
                <li>facilitate Mutual Syncs;</li>
                <li>process rewards and process withdrawals;</li>
                <li>provide customer support and prevent fraud;</li>
                <li>improve Platform performance and personalise content;</li>
                <li>display relevant Businesses and deliver Business Stories;</li>
                <li>send service notifications and comply with legal obligations.</li>
              </ul>
              <p className="text-ink">
                We process only the information reasonably necessary for these purposes.
              </p>
            </section>

            {/* Section 11.5 */}
            <section>
              <h2>
                11.5 Business Targeting
              </h2>
              <p>
                Businesses may use targeting tools provided by Nelo to display campaigns to relevant audiences. Targeting is based on categories such as approximate location, interests, age group, business category preferences, Platform activity, and account verification status.
              </p>
              <p className="text-ink">
                Businesses do not receive unrestricted access to your personal information simply because you are included in a target audience.
              </p>
            </section>

            {/* Section 11.6 & 11.7 */}
            <section>
              <h2>
                11.6 &amp; 11.7 Sharing Your Information
              </h2>
              <p>
                Nelo may share information with authorised payment providers, identity verification providers, cloud hosting providers, analytics providers, customer support providers, regulatory authorities where legally required, and law enforcement where legally required.
              </p>
              <p className="legal-note-brand">
                🔒 We do not sell your personal information to third parties.
              </p>
              <p>
                Where you voluntarily establish a Mutual Sync with a Business, Nelo may share information reasonably necessary to facilitate that relationship, including your name, verified phone number where required for the service, communication preferences, and profile information you choose to make available.
              </p>
            </section>

            {/* Section 11.8 & 11.9 */}
            <section>
              <h2>
                11.8 &amp; 11.9 Data Security &amp; Retention
              </h2>
              <p>
                Nelo implements commercially reasonable technical and organisational measures designed to protect personal information against unauthorised access, accidental loss, destruction, misuse, alteration, or unlawful disclosure. These measures include encryption, access controls, authentication procedures, monitoring systems, and secure cloud infrastructure.
              </p>
              <p>
                We retain personal information only for as long as reasonably necessary to provide our services, comply with legal obligations, resolve disputes, prevent fraud, and enforce our agreements. When information is no longer required, it will be securely deleted or anonymised where reasonably practicable.
              </p>
            </section>

            {/* Section 11.10 */}
            <section>
              <h2>
                11.10 Your Privacy Rights
              </h2>
              <p>Subject to applicable law, you may have the right to:</p>
              <ul>
                <li>access your personal information;</li>
                <li>correct inaccurate information &amp; update your account information;</li>
                <li>request deletion of certain information;</li>
                <li>withdraw consent where consent is the legal basis for processing;</li>
                <li>object to certain processing activities &amp; request a copy of your information.</li>
              </ul>
              <p>
                Requests may be submitted through Nelo Support. Certain requests may be limited where legal obligations require continued processing.
              </p>
            </section>

            {/* Section 11.11 – 11.17 */}
            <section>
              <h2>
                11.11 – 11.17 Additional Governance &amp; Contact
              </h2>
              
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div className="legal-note">
                  <h3>Marketing Communications</h3>
                  <p>
                    You may opt out of promotional communications at any time through your account settings. Essential service notifications relating to security, transactions, legal obligations, or account management will continue.
                  </p>
                </div>

                <div className="legal-note">
                  <h3>International Transfers</h3>
                  <p>
                    Where necessary to operate the Platform, information may be processed or stored internationally with appropriate safeguards in accordance with applicable data protection laws.
                  </p>
                </div>

                <div className="legal-note">
                  <h3>Children&apos;s Privacy</h3>
                  <p>
                    Nelo is not intended for children under the legal age. We do not knowingly collect personal information from children who are not legally permitted to use the Platform.
                  </p>
                </div>

                <div className="legal-note">
                  <h3>Automated Decision-Making</h3>
                  <p>
                    Automated systems assist with fraud detection, campaign matching, and security monitoring. Important decisions affecting Users involve human review where appropriate.
                  </p>
                </div>
              </div>

              <div className="legal-note">
                <div className="flex items-center gap-2">
                  <ShieldCheck className="h-5 w-5 text-brand-ink" aria-hidden="true" />
                  <h3>11.17 Privacy Support &amp; Enquiries</h3>
                </div>
                <p>
                  Questions, requests, or complaints relating to this Privacy Policy may be submitted through Nelo&apos;s official support channels. Where required by law, Nelo will respond within the applicable statutory timeframes.
                </p>
              </div>
            </section>
      </div>
    </LegalPage>
  );
}
