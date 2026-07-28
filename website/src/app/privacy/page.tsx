import React from 'react';
import Link from 'next/link';
import Navbar from '@/components/Navbar';
import Footer from '@/components/Footer';
import { ArrowLeft, ShieldCheck, Lock } from 'lucide-react';

export const metadata = {
  title: 'Privacy Policy — NELO Marketplace Legal Handbook',
  description: 'Official Privacy Policy detailing data collection, consent rules, security, user privacy rights, and 2-way contact exchange privacy.',
};

/**
 * Full Text-Based Privacy Policy Page.
 * Uses exact text from Section 11 of nelo/assets/legal/term_policies_conditions.md.
 */
export default function PrivacyPage(): React.JSX.Element {
  return (
    <div className="min-h-screen bg-slate-50 text-slate-950 flex flex-col font-sans">
      <Navbar />

      <main className="flex-1 max-w-[1480px] mx-auto px-4 sm:px-8 lg:px-12 py-24 sm:py-32">
        
        {/* Navigation Breadcrumb */}
        <div className="mb-8">
          <Link 
            href="/"
            className="inline-flex items-center gap-2 text-xs font-bold text-slate-600 hover:text-slate-950 transition-colors bg-white px-3.5 py-2 rounded-full border border-slate-200 shadow-sm"
          >
            <ArrowLeft className="w-4 h-4 text-emerald-600" />
            <span>Back to Marketplace</span>
          </Link>
        </div>

        {/* Legal Paper Container Card */}
        <div className="bg-white rounded-[15px] border border-slate-200 shadow-sm p-6 sm:p-12 lg:p-16 space-y-10">
          
          {/* Document Header */}
          <div className="border-b border-slate-200 pb-8 space-y-3">
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-emerald-50 border border-emerald-200 text-emerald-800 text-xs font-bold uppercase tracking-wider">
              <Lock className="w-3.5 h-3.5" />
              <span>Section 11 · Legal Handbook</span>
            </div>
            
            <h1 className="text-3xl sm:text-5xl font-black text-slate-950 tracking-tight">
              Privacy Policy
            </h1>
            
            <div className="flex flex-wrap items-center gap-4 text-xs font-semibold text-slate-500 pt-1">
              <span>NELO Marketplace Version 1.1</span>
              <span>·</span>
              <span>Effective Date: Official Release</span>
              <span>·</span>
              <span className="text-emerald-700 font-bold">Nigeria Data Protection Act (NDPA) Compliant</span>
            </div>
          </div>

          {/* Full Text Paragraphs */}
          <div className="prose max-w-none text-slate-800 space-y-8 text-sm sm:text-base leading-relaxed">
            
            <div className="p-4 sm:p-6 rounded-[15px] bg-slate-50 border border-slate-200 space-y-2 text-slate-700">
              <p className="font-medium">
                Nelo (&quot;Nelo&quot;, &quot;we&quot;, &quot;our&quot;, or &quot;us&quot;) is committed to protecting your privacy and handling your personal information responsibly. This Privacy Policy explains what information we collect, how we use it, how we protect it, and the choices available to you.
              </p>
              <p className="font-medium">
                This Privacy Policy applies to every User, Business, visitor, and any other person who accesses or uses the Nelo Platform.
              </p>
              <p className="font-medium">
                By creating an account or using Nelo, you acknowledge that you have read and understood this Privacy Policy.
              </p>
            </div>

            {/* Section 11.1 */}
            <section className="space-y-3">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950 border-b border-slate-100 pb-2">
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
            <section className="space-y-4">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950 border-b border-slate-100 pb-2">
                11.2 Information We Collect
              </h2>
              <p>
                Depending on how you use Nelo, we may collect the following information.
              </p>

              <div className="space-y-4 pl-4 border-l-2 border-emerald-500">
                <div>
                  <h3 className="font-bold text-slate-950 text-base">Personal Information</h3>
                  <ul className="list-disc list-inside space-y-1 text-slate-700 mt-1">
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
                  <h3 className="font-bold text-slate-950 text-base">Business Information</h3>
                  <p className="text-xs text-slate-500 mb-1">For Business accounts we may collect:</p>
                  <ul className="list-disc list-inside space-y-1 text-slate-700">
                    <li>Business name &amp; Business registration number</li>
                    <li>Industry &amp; Business address</li>
                    <li>Business phone number &amp; Business email</li>
                    <li>Business logo &amp; Business description</li>
                    <li>Business verification documents</li>
                  </ul>
                </div>

                <div>
                  <h3 className="font-bold text-slate-950 text-base">Identity Verification Information</h3>
                  <p className="text-xs text-slate-500 mb-1">Where verification is required, we may collect:</p>
                  <ul className="list-disc list-inside space-y-1 text-slate-700">
                    <li>Government-issued identification &amp; Selfie verification</li>
                    <li>Proof of address &amp; CAC documents</li>
                    <li>Tax identification information &amp; other required documents</li>
                  </ul>
                </div>

                <div>
                  <h3 className="font-bold text-slate-950 text-base">Financial Information</h3>
                  <ul className="list-disc list-inside space-y-1 text-slate-700">
                    <li>Bank account information &amp; Transaction records</li>
                    <li>Withdrawal requests &amp; Deposit records</li>
                    <li>Campaign funding history &amp; Payment processor transaction references</li>
                  </ul>
                  <p className="text-xs font-bold text-emerald-800 mt-2 bg-emerald-50 p-2.5 rounded-lg border border-emerald-200">
                    Nelo does not store your debit or credit card details. Card payments are processed by authorised third-party payment providers.
                  </p>
                </div>

                <div>
                  <h3 className="font-bold text-slate-950 text-base">Device Information</h3>
                  <ul className="list-disc list-inside space-y-1 text-slate-700">
                    <li>Device type &amp; Operating system</li>
                    <li>Device identifiers &amp; App version</li>
                    <li>IP address, Language settings, Time zone &amp; Crash reports</li>
                  </ul>
                </div>

                <div>
                  <h3 className="font-bold text-slate-950 text-base">Usage Information</h3>
                  <ul className="list-disc list-inside space-y-1 text-slate-700">
                    <li>Login history &amp; Business searches</li>
                    <li>Story views &amp; Campaign participation</li>
                    <li>Mutual Sync activity &amp; Reward history</li>
                    <li>Feature usage, Session duration &amp; Referral activity</li>
                  </ul>
                </div>

                <div>
                  <h3 className="font-bold text-slate-950 text-base">Communication Information</h3>
                  <p className="text-slate-700">
                    Where communication features are available, we may collect customer support enquiries, feedback, abuse reports, notification preferences, and messaging metadata where permitted by law. Nelo does not routinely access private conversations occurring outside the Platform.
                  </p>
                </div>
              </div>
            </section>

            {/* Section 11.3 */}
            <section className="space-y-3">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950 border-b border-slate-100 pb-2">
                11.3 How We Collect Information
              </h2>
              <p>Information may be collected:</p>
              <ul className="list-disc list-inside space-y-1 text-slate-700">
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
            <section className="space-y-3">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950 border-b border-slate-100 pb-2">
                11.4 Why We Use Your Information
              </h2>
              <p>We use personal information to:</p>
              <ul className="list-disc list-inside space-y-1 text-slate-700">
                <li>create and manage accounts;</li>
                <li>verify identities;</li>
                <li>facilitate Mutual Syncs;</li>
                <li>process rewards and process withdrawals;</li>
                <li>provide customer support and prevent fraud;</li>
                <li>improve Platform performance and personalise content;</li>
                <li>display relevant Businesses and deliver Business Stories;</li>
                <li>send service notifications and comply with legal obligations.</li>
              </ul>
              <p className="font-semibold text-slate-900">
                We process only the information reasonably necessary for these purposes.
              </p>
            </section>

            {/* Section 11.5 */}
            <section className="space-y-3">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950 border-b border-slate-100 pb-2">
                11.5 Business Targeting
              </h2>
              <p>
                Businesses may use targeting tools provided by Nelo to display campaigns to relevant audiences. Targeting is based on categories such as approximate location, interests, age group, business category preferences, Platform activity, and account verification status.
              </p>
              <p className="font-bold text-slate-950">
                Businesses do not receive unrestricted access to your personal information simply because you are included in a target audience.
              </p>
            </section>

            {/* Section 11.6 & 11.7 */}
            <section className="space-y-3">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950 border-b border-slate-100 pb-2">
                11.6 &amp; 11.7 Sharing Your Information
              </h2>
              <p>
                Nelo may share information with authorised payment providers, identity verification providers, cloud hosting providers, analytics providers, customer support providers, regulatory authorities where legally required, and law enforcement where legally required.
              </p>
              <p className="font-black text-emerald-800 bg-emerald-50 p-3 rounded-[12px] border border-emerald-200">
                🔒 We do not sell your personal information to third parties.
              </p>
              <p>
                Where you voluntarily establish a Mutual Sync with a Business, Nelo may share information reasonably necessary to facilitate that relationship, including your name, verified phone number where required for the service, communication preferences, and profile information you choose to make available.
              </p>
            </section>

            {/* Section 11.8 & 11.9 */}
            <section className="space-y-3">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950 border-b border-slate-100 pb-2">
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
            <section className="space-y-3">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950 border-b border-slate-100 pb-2">
                11.10 Your Privacy Rights
              </h2>
              <p>Subject to applicable law, you may have the right to:</p>
              <ul className="list-disc list-inside space-y-1 text-slate-700">
                <li>access your personal information;</li>
                <li>correct inaccurate information &amp; update your account information;</li>
                <li>request deletion of certain information;</li>
                <li>withdraw consent where consent is the legal basis for processing;</li>
                <li>object to certain processing activities &amp; request a copy of your information.</li>
              </ul>
              <p className="text-xs text-slate-500">
                Requests may be submitted through Nelo Support. Certain requests may be limited where legal obligations require continued processing.
              </p>
            </section>

            {/* Section 11.11 – 11.17 */}
            <section className="space-y-4 pt-4 border-t border-slate-200">
              <h2 className="text-xl sm:text-2xl font-black text-slate-950">
                11.11 – 11.17 Additional Governance &amp; Contact
              </h2>
              
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div className="p-4 rounded-[15px] bg-slate-50 border border-slate-200 space-y-1">
                  <h3 className="font-bold text-slate-950 text-sm">Marketing Communications</h3>
                  <p className="text-xs text-slate-600">
                    You may opt out of promotional communications at any time through your account settings. Essential service notifications relating to security, transactions, legal obligations, or account management will continue.
                  </p>
                </div>

                <div className="p-4 rounded-[15px] bg-slate-50 border border-slate-200 space-y-1">
                  <h3 className="font-bold text-slate-950 text-sm">International Transfers</h3>
                  <p className="text-xs text-slate-600">
                    Where necessary to operate the Platform, information may be processed or stored internationally with appropriate safeguards in accordance with applicable data protection laws.
                  </p>
                </div>

                <div className="p-4 rounded-[15px] bg-slate-50 border border-slate-200 space-y-1">
                  <h3 className="font-bold text-slate-950 text-sm">Children&apos;s Privacy</h3>
                  <p className="text-xs text-slate-600">
                    Nelo is not intended for children under the legal age. We do not knowingly collect personal information from children who are not legally permitted to use the Platform.
                  </p>
                </div>

                <div className="p-4 rounded-[15px] bg-slate-50 border border-slate-200 space-y-1">
                  <h3 className="font-bold text-slate-950 text-sm">Automated Decision-Making</h3>
                  <p className="text-xs text-slate-600">
                    Automated systems assist with fraud detection, campaign matching, and security monitoring. Important decisions affecting Users involve human review where appropriate.
                  </p>
                </div>
              </div>

              <div className="p-5 rounded-[15px] bg-slate-950 text-white space-y-2 mt-6">
                <div className="flex items-center gap-2">
                  <ShieldCheck className="w-5 h-5 text-lime-400" />
                  <h3 className="font-extrabold text-sm text-lime-400">11.17 Privacy Support &amp; Enquiries</h3>
                </div>
                <p className="text-xs text-slate-300 leading-relaxed">
                  Questions, requests, or complaints relating to this Privacy Policy may be submitted through Nelo&apos;s official support channels. Where required by law, Nelo will respond within the applicable statutory timeframes.
                </p>
              </div>
            </section>

          </div>

        </div>

      </main>

      <Footer />
    </div>
  );
}
