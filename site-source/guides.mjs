// SPDX-License-Identifier: Apache-2.0
/* Editorial summaries. Keep each canonical URL as the source of current details. */
const c='https://github.com/codling-app/codling/blob/main/',b='https://github.com/codling-app/burrow/blob/main/docs/';
export const guides={
 undo:{
  link:'Undo changes',title:'Undo your <em>last change.</em>',icon:'undo',
  lead:'An update stopped a tweak from working. Before trying another change, check what Codling can put back.',
  blocks:[
   ['Before a change','<p>Codling records the installed package set. If the operation removes or replaces a package, Codling also keeps a copy of that package.</p>'],
   ['Open Queue','<p>Look at <strong>Last Change</strong> to see the most recent operation. Choose <strong>Undo Last Change</strong> to review what will be removed or restored.</p>'],
   ['Confirm the package list','<p>Check that the preview matches the change you intended to reverse. Confirm to apply it, or leave the review without making another change.</p><p>This recovery covers the latest package operation. Keep a separate backup for personal files and device settings.</p>']
  ],related:['safe-mode','compatibility','security']
 },
 'safe-mode':{
  link:'Safe Mode',title:'Safe Mode <em>with Burrow.</em>',icon:'shield',
  lead:'A tweak can disrupt one app while working in others. Burrow can limit the response to the affected app.',
  url:'https://github.com/codling-app/burrow',btn:'View Burrow',
  blocks:[
   ['When an app keeps crashing','<p>Safe Mode needs the Burrow loader. When crash reports repeatedly point to the same tweak, Burrow can disable its package for that process. Codling identifies the suspect.</p>'],
   ['Check the result','<p>Try the app again. You can also disable an individual tweak for one app yourself. Other apps can continue using it.</p>'],
   ['What to expect','<p>Safe Mode is experimental. Several tweaks can touch the same code, so the first suspect can be wrong. The team publishes both successful and missed identifications in its <a href="accuracy.html">test results</a>.</p>']
  ],related:['migration','accuracy','developers']
 },
 compatibility:{
  link:'Compatibility',title:'Check before <em>installing.</em>',icon:'phone',
  lead:'The device requirements for Codling and the iOS requirements for a particular package are separate checks.',
  blocks:[
   ['Start with the device','<p>Codling needs iOS or iPadOS 15 or later and an A12 chip or newer. Check <a href="index.html#devices">supported models and jailbreaks</a> before choosing a build.</p>'],
   ['Match the package','<p>Dopamine Rootless uses <code>iphoneos-arm64</code>. Dopamine RootHide uses <code>iphoneos-arm64e</code>. Rootful builds are outside the 1.0 plan.</p>'],
   ['Read the evidence','<p>For each package Codling looks for version requirements in dependencies, tags and the package name. It shows where the information came from. Missing metadata leaves compatibility uncertain.</p>']
  ],related:['repositories','source-warnings','undo']
 },
 security:{
  link:'Security review',title:'Security <em>review.</em>',small:'How the project reviewed installation, payments, links and signatures.',icon:'shield',
  lead:'The Codling 0.1 review documents the code examined on November 21, 2026, and the fixes that followed.',
  url:c+'docs/security-review-0.1.md',btn:'Read the review',
  blocks:[
   ['What the team examined','<p>Codling’s interface runs separately from the helper that installs packages. The review covers how requests reach that helper, how links open and how Codling handles payment responses.</p>'],
   ['Source identity','<p>The source page reports whether a device trusts the signing key. An unsigned index, an unknown key and a failed signature check have different meanings. Read the source status before deciding to continue.</p>'],
   ['Scope and follow-up','<p>The review records findings against a specific revision and explains the changes made. For a new concern, follow the <a href="reporting.html">private reporting process</a>.</p>']
  ],related:['reporting','repositories','source-warnings']
 },
 repositories:{
  link:'Repository owners',title:'Publish a <em>repository.</em>',small:'Package metadata, signing and the listings your users see.',icon:'stack',
  lead:'Codling reads APT repositories. A complete index helps users decide whether a package is right for their device.',
  url:c+'docs/repository-owners.md',
  blocks:[
   ['Publish the index','<p>Include package indexes and their checksums in the release metadata. Sign the release and make your public key available to users. Review how the device reports trust for your source.</p>'],
   ['Identify the right builds','<p>Set the architecture and describe supported firmware in your dependency metadata. Give each package a recognizable name and a useful first line in its description.</p>'],
   ['Preview the listing','<p>Check the fallback description as well as any native or web depiction. For a paid repository, test the provider sign-in and the experience of installing an existing purchase.</p>']
  ],related:['compatibility','security','developers']
 },
 developers:{
  link:'Tweak developers',title:'Develop for <em>Burrow.</em>',small:'Existing tweak compatibility and Burrow’s optional developer interfaces.',icon:'code',
  lead:'Start with the interfaces you already use. Burrow supports the existing Cydia Substrate and libhooker interfaces.',
  url:b+'api.md',btn:'Open developer docs',
  blocks:[
   ['Existing projects','<p>Many tweaks can keep their current build. Test where the tweak loads and how the affected app behaves under each supported loader.</p>'],
   ['Optional interfaces','<p>Burrow adds more specific failure information and lets a group of related changes succeed or fail together. Its developer reference explains availability across engines.</p>'],
   ['Check recovery','<p>Include crash recovery in your test plan. Confirm that an app remains usable if your tweak is disabled. Review the limitations of experimental <a href="safe-mode.html">Safe Mode</a>.</p>']
  ],related:['safe-mode','migration','accuracy']
 },
 migration:{
  link:'Moving from ElleKit',title:'Moving from <em>ElleKit.</em>',icon:'stack',
  lead:'Burrow separates the loader that selects tweaks from the engine they use. The project documents a staged transition and a way back.',
  url:b+'migrating-from-ellekit.md',btn:'Open migration guide',
  blocks:[
   ['Before the switch','<p>Read the current guide for your jailbreak and review its rollback procedure first. Installing Burrow alongside ElleKit leaves the current loader unchanged until you switch.</p>'],
   ['One stage at a time','<p>The documented sequence starts with the loader. Check your apps and their tweaks before considering the engine. Loader support enables the per-app Safe Mode behavior.</p>'],
   ['If something changes','<p>The project describes a 15-minute monitoring window after each stage for repeated SpringBoard crashes. Refer to the current guide for the manual return path as well.</p>']
  ],related:['safe-mode','accuracy','developers']
 },
 accuracy:{
  link:'Safe Mode results',title:'Safe Mode <em>results.</em>',icon:'activity',
  lead:'The suspected tweak and the one that caused a crash can differ. The Burrow team publishes missed cases alongside successful ones.',
  url:b+'accuracy.md',btn:'See the test records',
  blocks:[
   ['Public crash reports','<p>In a sample of 49 reports with a confirmed tweak cause, the project identified the right tweak in 32 cases. It named another tweak twice and made no identification in 15 cases.</p>'],
   ['Controlled scenarios','<p>In 11 deliberately reproduced crashes, the first suspect was correct eight times, incorrect twice and missing once. These scenarios are separate from the public reports.</p>'],
   ['Reading the results','<p>A correct first identification and a successful recovery are different outcomes. These counts describe a particular set of tests. Consult the live report for revisions and additional cases.</p>']
  ],related:['safe-mode','developers','reporting']
 },
 'source-warnings':{
  link:'Source warnings',title:'Understand <em>source warnings.</em>',icon:'alert',
  lead:'Codling checks for reports that a repository has distributed paid software without permission.',
  url:c+'docs/piracy-sources.md',btn:'Read the evidence',
  blocks:[
   ['What the label means','<p>Published reports inform the list. Check the linked evidence and the publisher’s original distribution channel before deciding which source to use.</p>'],
   ['Where the check runs','<p>The lookup uses a list on your device. Codling does not send the repository address to a remote checker. A flagged entry remains visible and the choice stays with you.</p>'],
   ['Separate checks','<p>A distribution warning answers a different question from a repository signature. Check both the source history and the signing information on its page.</p>']
  ],related:['security','repositories','compatibility']
 },
 performance:{
  link:'Refresh benchmark',title:'Refresh <em>benchmark.</em>',icon:'activity',
  lead:'The team timed three ordinary refreshes per app on November 21, 2026, using the same 14 sources over 5G.',
  url:c+'docs/speed-0.1.md',btn:'Read the methodology',
  blocks:[
   ['Test device','<p>The test used an iPhone 14 Pro Max on iOS 16.3.1 with Dopamine Rootless. The Codling build was 0.1.0~dev.116. The test record does not identify the Sileo version.</p>'],
   ['Recorded times','<table><thead><tr><th scope="col">Run</th><th scope="col">Codling</th><th scope="col">Sileo</th></tr></thead><tbody><tr><th scope="row">1</th><td>2.6 s</td><td>4.0 s</td></tr><tr><th scope="row">2</th><td>1.8 s</td><td>3.9 s</td></tr><tr><th scope="row">3</th><td>2.1 s</td><td>4.0 s</td></tr><tr><th scope="row">Mean</th><td>2.2 s</td><td>4.0 s</td></tr></tbody></table>'],
   ['What the timer covers','<p>The team timed the visible refresh indicator. Codling continues updating apt in the background, so an installation may still need to wait. Results vary with network conditions. The report also lists an earlier round excluded after a signal drop.</p>']
  ],related:['repositories','compatibility','security']
 },
 reporting:{
  link:'Report a security issue',title:'Report a <em>security issue.</em>',icon:'lock',
  lead:'Send security concerns privately through the project’s GitHub security channel. Keep sensitive details out of public issues.',
  url:c+'SECURITY.md',btn:'View security policy',
  blocks:[
   ['What to include','<p>Describe what happened, how to reproduce it, the Codling version, the operating system version and the jailbreak used. Remove personal identifiers and private credentials.</p>'],
   ['Where to send it','<p>On the <a href="https://github.com/codling-app/codling">Codling repository</a>, use the Security tab and choose <strong>Report a vulnerability</strong>. The policy lists the components the team reviews.</p>'],
   ['Release checks','<p>To check the origin of a downloaded package, use the <a href="index.html#open">build verification instructions</a> for the repository that built your version.</p>']
  ],related:['security','source-warnings','repositories']
 }
};
