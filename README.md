# [KeyBind](https://corz.org/windows/software/KeyBind/)

<div> <a href="https://corz.org/windows/software/KeyBind/#download-KeyBind"><img alt="KeyBind logo, in large 256 pixel size." src="https://corz.org/windows/software/KeyBind/img/KeyBind_shadow.png" title="KeyBind - Do anything when you do anything" /></a></div>




<h1>KeyBind</h1>

<h4 style="margin-top:-0.66rem">Do <em>anything</em> when you <em>do anything.<br>
Or anything happens at all!</em></h4>





<div id="section-What_is_KeyBind" class="clear-small"></div>
<h2>What is KeyBind?</h2>

KeyBind is an automation tool. It performs "Tasks", which are one or more commands it understands, covering most areas of your computing experience. Basically, if you can do it, KeyBind can probably do it <em>for you</em>. KeyBind comprises four main methods for activating these tasks:

<ul>
<li>
<h2>HotKeys</h2>
<p>You press a key or combination of keys and/or mouse button or wheel.
</li>
<li>
<h2>Triggers</h2>
<p>When a window or program is activated or an <em>event</em> occurs (shutdown, screen lock, login, idle, Bluetooth connect, USB drive unplugged, etc.) or a change is detected in the system ClipBoard, KeyBind is <em>triggered</em>.
</li>
<li>
<h2>Sentinels</h2>
<p>Sentinels can "watch" folders or files, detecting when a watched folder has a new file land in it, or a watched file has changed in any way. And then do something about it.
</li>
<li>
<h2>Schedules</h2>
<p>You set a time and/or date for the Task to be run. These can be repeating, one-off, whatever you like.
</li>
</ul>

<br>




<div id="section-What_is_a_Task" class="clear-small"></div>
<h2>What is a "Task"?</h2>

<p>A Task can be a simple KeyBind command, a string of commands, or the path to a <code>.kc</code> script, which is itself no more than a simple list of commands.

<p>There is a <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php" title="KeyBind User Commands Manual" id="link-internal-keybind-commands">huge list of commands</a> these days covering everything from basic file input/output, GUI elements like dialogs, inputs, progress bars and such, mouse controls (move, click, wheel, drag, etc.), speech, beeps, system control, downloading, and much, much more.

<p>Logic handling enables you to perform basic <code><a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#If">If</a>/Then/<a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#Else">Else</a></code>, even <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#ForEach"><code>ForEach</code></a> structures, and with variable loading and saving it all amounts to a pretty useful little scripting language for all kinds of automation tasks.

<p>Check out <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php" title="KeyBind User Commands, the full list of task commands" id="link-internal-user-commands">KeyBind User Commands</a> for the full list of all the available commands.



<br>
<br>


<div id="section-Why_this_is_essential_software" class="clear-small"></div>
<h2>Why this is essential software.</h2>

<p>I don't use all of KeyBind's functions myself. Not even close. I think up stuff I want KeyBind to be doing for me, or more often, stuff that KeyBind <em>should</em> be doing, then code it, then keep on using the same basic functions I use every day, many, <em>many</em> times a day.

<p>I recently coded up a simple counter so that whenever KeyBind <em>does</em> something for me, it increments the counter. In under a day and a half that counter hit four thousand.

<p>That's 4000 x "Time Saved", let's say it was only 5 seconds; find a window handle, resize (faster with KDE-Mover-Sizer, ten seconds in vanilla Windows 11!), or just a second, finding some "x" to close a window, or whatever, so let's say a mean of 2.5 seconds per task, multiplied by 4000 equals two hours, forty six minutes, and forty seconds. In less than two days KeyBind saved me almost three hours! I'm just doing these calculations now and realising how barmy it is that I haven't realeased this to the world for almost TEN YEARS! Sorry about that.

<p>For me, that's more than ten extra hours a week, every week, hours I can spend with my kids, or more likely this last couple months, coding KeyBind! But still, TEN HOURS. PER WEEK. Read that again. You use KeyBind, you get ten extra hours a week. <em>Not a small thing.</em>

<p>My AI tells me this actually equates to 13 hours, 2 minutes, 13 seconds PER WEEK; that's 2 days, 7 hours, 53 minutes, 20 seconds PER MONTH, and a Holy-Shit Whopping 28 days, 4 hours, 21 minutes, 5 seconds PER Year. So use KeyBind and you owe me a month's wages every year, boyo!

<p>Nah just kidding, KeyBind is 100% FREE. Binaries and full source available. Help yourself.

<br>
<br>



<div id="section-What_I_use_KeyBind" class="clear-small"></div>
<h4>What I use KeyBind for <em>all the time</em> ...</h4>

<ul>

<li><code>Esc</code> to close tabs and/or windows, just <em>everything</em>; it's muscle memory now.</li>

<li><code>Alt+F2</code> to copy selected file's name to clipboard</li>

<li><code>Win+F2</code> to paste clipboard text to a selected file's name. (often used immediately after preceding command)</li>

<li><code>Ctrl+Alt+Numpad[X]</code> -&gt; move a window into that quadrant (numeric keypad is perfect for this, the keys correspond to your desktop quadrants), *just* the way I like it there, my Explorer window positions are context-specific. <code>Ctrl+Alt+Numpad5</code> moves ALL windows to their default position and size, whatever it might be. More muscle memory for me.</li>

<li><code>Ctrl+Shift+C</code> to Copy append to ClipBoard (creates a ClipBoard slot, we can play with these)</li>

<li><code>Ctrl+Shift+X</code> to Cut append to ClipBoard (also creates a slot)</li>

<li><code>Ctrl+Alt+V</code> to Paste any text as plain text.</li>

<li>Actually this is a massive list! No way I can cover these here.

<p>I made a set of sample HotKeys you can install, with some of my favourites (definitely recommended!).</li>

</ul>




<br>

<h3>Then there's all the other stuff KeyBind <em>just does</em> for me, in the background. Keep on scrolling for the full picture ...</h3>



<br>

<div id="section-HotKeys" class="clear-small"></div>
<h2>HotKeys.<br>

<small>Got To Be Startin' Somethin'</small></h2>
<ul>
<li>You can give almost any keystroke (Windows reserves some HotKeys for itself) a <strong>Task</strong>. "Task" is a technical term we use to describe something KeyBind will do; basically a command or string of commands, for example something like <code>Ctrl+Win+Alt+K</code>, which simply runs the <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#ShowHotKeys"><code>ShowHotKeys()</code></a> command. This lists your current HotKeys in a dialog with useful controls and is used a lot.</li>

<li>You can create global HotKeys that work the same everywhere, or HotKeys that only activate inside specified apps, or both, or <em>sequentially</em> both; i.e. close tabs <em>then</em> the program, when it's the last tab; pretty much any scenario is possible. For me, <code>Esc</code> closes EVERYTHING. I set it up that way. For some apps that closes tabs, for others it closes the whole program, sometimes both; but for me, essentially it <em>always does the same thing</em>.</li>

<li>You can have KeyBind type boilerplate, snippets, dates (<code>Ctrl+Alt+A</code> types today's date. If I need to reload KeyBind, during development, the few seconds this feature isn't available are painful! That's usually exactly when I'm messing with landmark backups and need a datestamp NOW!) and symbols without actually typing them. Once you get used to working this way, you will not go back.</li>

<li>Repetitive tasks are instant candidates for some KeyBind hands-free action; automatic mouse and keystrokes, clicks, drags, pauses, drags; create elaborate repeating actions.. Drag image from website into folder, click website's "next" image button, wait a sec, drag next image into folder.. and so on. </li>

<li>Of course that image always has the same name. Darned eBay! But that's okay, as the folder is a "watched" folder and a Sentinel will take care of it, renaming and moving and whatever else I setup for that type of dropped file.</li>

<li>The HotKeys setup is super-simple, with clicky controls or just hit "Bind" (<code>Alt+B</code>), mash whatever keys you need.</li>

<li>As mentioned, <code>Ctrl+Win+Alt+K</code> (in the default keys) brings up a list of your current HotKeys, in <em>any</em> scope. In there you can hit any modifier combination to highlight matching HotKeys, filter the list by text (it opens with the filter activated, ready for typing), even edit HotKeys right there at any time, without opening KeyBind's Config Editor.</li>

<li>When I pour boiling water into my mug for a brew, I start a 2m countdown timer on a HotKey, so I don't forget about it. <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#CountDown"><code>CountDown()</code></a> is a KeyBind command, but it's a much more useful command when you give it a HotKey. I drop in a tea-bag, walk through to my PC, hit my HotKey for <code>CountDown(2m)</code>and two minutes later is tea time! KeyBind can do whole lot of things that make life easier.</li>

<li>KeyBind <em>owns</em> <code>Ctrl+Win+Alt</code> (as developers are scared of using the Windows key, KeyBind grabbed it) and uses this combo for <em>all</em> native HotKeys, you just mash that row, and go. (The sample HotKeys deliberately use other combinations, such as Ctrl+Alt, on purpose: they are examples for you to copy and change, not KeyBind's own controls.) Of course that is configurable, but this combination does make it easy to remember HotKeys; M for the <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#Mag"><code>Mag()</code></a>, T for a new trigger, S for a new sentinel, F5 reloads, and well, dozens of others.</li>

<li>I use KeyBind around 3000 times a day (it has a built-in counter; my plan being, for landmarks like <em>one million</em> uses, hit you up for a donation). I don't notice it, it's mostly muscle memory now; mash the row, hit "," for config, mash the row hit H to create a new HotKey. You're getting the jist!

<p>I move windows around my desktop, into my ten preferred places with <code>Ctrl+Alt+NumPadX</code>, <code>Ctrl+Alt+5</code> puts <em>every</em> app exactly where I like it to be (the numpad provides a perfect placement control), no matter where or how big that might be. Some windows do it themselves (with KeyBind's help, of course) so <em>I don't have to</em>.

<p>Downloads are bottom-left, media is top-left, configs middle-right, and so on; I always know where to look. In ALL my apps I use <code>Ctrl+Alt+Numpad5</code> to set the default size and position, browsers and editors big and wide, log viewer tall and left, and so on; but that's just how <em>I</em> like things. I like to throw windows around, knowing I can get them back to my preferred position instantly, some I just have them to do it when I click on them.

</li>

<li>KeyBind enables you to basically do whatever you want, on a HotKey.
<p>Also on a click, but that's another story.</li>
</ul>


<br>

<div id="section-Triggers" class="clear-small"></div>
<h2>Triggers.<br>
<small>Can you feel it?</small></h2>
<ul>

<li>Trigger KeyBind Tasks when windows appear, System events occur, or the ClipBoard changes.</li>

<li>System events like sign-in, power, hardware, network, activity or lack of it, USB, WiFi, and <em>many</em> others, can all trigger KeyBind to <em>do something</em>, i.e. a Task.</li>

<li>ClipBoard triggers can fire on <em>every</em> update (I log all my clipboard operations to a file which often comes in handy) or when copied text matches, or <em>contains</em> your trigger, even using regular expression.

<p>As a test, a long time ago, I created a Trigger that fires when the word "foo" enters my clipboard, so I get, <code><em>"Foo! And that's the foo!"</em></code> in Microsoft Hazel whenever I copy any text containg the word "foo". Years later, I still haven't deleted it, and I get a kick out of it every time. This facility also has <em>actual</em> uses.</li>

<li>No HotKey required, Triggers run Tasks so you don't have to, reacting the instant <em>anything</em> happens.</li>

</ul>


<br>

<div id="section-Sentinels" class="clear-small"></div>
<h2>Sentinels.<br>

<small>You know it feels like, somebody's watching me..</small></h2>
<ul>
<li>I have a fetish for naughty pictures popping up where they shouldn't and dropping an image into a specific folder, even if it's exactly the same name as the one I just dropped, is <em>handled</em>; renamed, moved, whatever, <em>sorted</em>, next!

<p>That's a <strong>Folder Sentinel</strong>. You can setup any number of these babies, with different handling for different kinds of files.</li>

<li>Working with AI, I like to see exactly what file changed and when, so certain files are <em>watched</em>, and I get a wee notification in the bottom-left of my desktop for three seconds when those files get changed in any way, including a brief report of the new size and number of lines (OMG! HOW many lines!?!). Other files are also watched, for different reasons.

<p>That's a <strong>File Sentinel</strong>. Again, you can setup any number of these (I mean, realistically, thousands would probably be pushing it, but hey, these are <em>your</em> resources! Dozens, even a few hundred active Sentinels will be unnoticable on most systems), even <em>link</em> them, so they can share the same Task; maybe a notification and/or <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#Beep"><code>Beep()</code></a> or whatever you need.</li>

<li>Use Sentinels to auto-sort downloads or <em>any</em> drop folder, filtered by configurable file types, with your own rules for each type; fix names, create numbered sequences, random names, date/time stamps, move files, and run <em>any</em> KeyBind command on the file at <em>any</em> point in the chain. </li>

<li>MBOX (email scanning) support; KeyBind can watch your inbox (or other mail box) for incoming mail and perform tasks when certain strings (words) are discovered. KeyBind only scans the most recent messages, not the entire mail file.</li>

<li>Automatically backup changed files, watch Windows' own system activity; whatever you need, the two basic types of entities on your file system (files and folders) can be monitored efficiently, and any change actioned upon, instantly (we use Windows messaging for this).</li>

<li>Sentinels can use <em>all</em> the regular commands as well as a few of their own, which makes them sound like Paladins or something; and indeed, they have superpowers.</em></li>


</ul>



<br>

<div id="section-Schedules" class="clear-small"></div>
<h2>Schedules.<br>

<small>Remember the Time..</small></h2>
<ul>

<li>Like most people, I use Google Calendar and the likes to keep track of birthdays. KeyBind can easily handle this for you, but is designed more with local-type reminders in mind; regular alerts, morning wake up calls, notifications of useful times and dates, like "OpenCode limit has resumed!", and focuses on making it easy to setup schedules <em>quickly</em>; you can basically setup a new schedule with all parameters and a complete task, in one command.

<li>When I'm working on my PC I get reminders every 30m, to take a break for my body - this gets automatically disabled if I'm away from the PC for 10m, re-enabled when/if I start working again, and <em>never</em> interrupts my movie players (my PC also runs the family screen).</li>

<li>Missed a Schedule while the PC was off/asleep? Not a problem. KeyBind will tell you about it.</li>

<li>Run any Task on a Schedule; once, daily, weekdays, weekends, yearly, whatever suits your needs. And the Task can be anything KeyBind can do, which is most things.</li>

<li>The possibilities are limitless. Also the info tips on that config tab are are good for a laugh.</li>
</ul>





<br>
<br>


<div id="section-Task_recorder" class="clear-small"></div>
<h2>Fully-Featured Task recorder.</h2>

<ul>
<li>You can record your actions into reusable scripts. Simply hit record and do stuff. KeyBind records what you do into KeyBind commands.</li>

<li>Capture mouse drags, clicks, wheel, typing, window focus, <em>anything</em>.</li>

<li>Your regular HotKeys remain active during recording (KeyBind automatically pauses background schedules and triggers to prevent background jobs interfering with your capture session) and you can choose to record the raw events the HotKey produced, or the HotKey itself, the task of which you might later want to change.</li>

<li>When you're done, the (optional) Recording Editor opens so you can edit, save or copy your script.</li>

<li><a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#Record"><code>Record()</code></a> and <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#StopRecording"><code>StopRecording()</code></a> can also be called from within tasks, as well as by the global start/stop recording HotKey (<code>Ctrl+Win+Alt+F9</code>) or KeyBind's System Tray menu.</li>

<li>With editing disabled, the script is simply saved to your supplied path, overwriting any existing file; if you don't supply a path, you get a Save dialog.</li>

<li>The editor enables you to fine-tune every action; reorder steps, edit parameters, test individual commands, and then save the complete sequence to your script library, available from your KeyBind tray menu or an Explorer click.</li>
</ul>




<br>
<br>

<div id="section-Config_editor" class="clear-small"></div>
<h2>Even <em>more</em> fully-featured configuration editor.</h2>
<ul>

<li>You can manage <em>everything</em> from KeyBind's Config Editor; HotKeys, Event Triggers, Sentinels, Schedules, as well as <em>many</em> options.</li>

<li>Not only a place to setup KeyBind's myriad features, but a great place to <em>test</em> your commands, play with your system's speech capabilities (also enable "hidden" voices), and much more. And yeah, of course there's a HotKey for it. (<code>Ctrl+Win+Alt+,</code>) &lt;- that's a comma.</li>

<li>100% mouse or 100% keyboard or <em>both</em> control.</li>

<li>All tabs share one common Task input, so you can move tasks between activation types (e.g. HotKey task -&gt; Schedule; there's also context menu commands for moving and copying Tasks around willy-nilly).</li>

<li>The first time you visit the Config Editor, you get a welcome message with a few crucial tips. You probably dismissed that dialog without reading it. Here they are again:

<ul>
<li>Options groups are free-form wrapping blocks. You can arrange them however you like; simply click their titles and drag them around into your own preferred order, which will of course be remembered.</li>

<li>If the window is resized, you may have options groups hidden below the bottom of the window. You can use scroll (your mouse wheel or pad) to access these other groups.

<p>Think of the whole options tab like a <em>page</em> and it will make more sense. It's this way so I can add new blocks of options at any time without having to think about where they might go, or fit; which better enables me to add new options in the first place!</li>

<li>Clicking any label reverts to the previous settings. If you mess up some setting, simply click its label and your old setting returns. Thereafter clicking the label will toggle back and forth between the two settings.</li>

</ul>
</li>

<li>Note: When you invoke the Config Editor, KeyBind will reload on its exit. </li>

<li>Also note: KeyBind hosts myriad ways to access live settings and edit the parameters of all your Tasks and their activation, general settings, etc., if you know what you are doing (i.e. the <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#KeyBind"><code>KeyBind()</code></a> command and the various <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#Control"><code>*Control()</code></a> commands, the corresponding dialogs, KeyBind System Tray menu, etc.).

<p>Here are the settings which are <em>only</em> available from inside the Config Editor (you can also simply edit your ini directly and reload):
<ul>
<li>Skip passwords (when recording).</li>
<li>Mail server configuration.</li>
<li>That's it!
<p>Obviously the Config Editor is awesome to use and makes editing everything <em>easy</em>, but in most cases it is actually <em>not required</em>.</li>
</ul>

<li>And if you were wondering, on looking at the variously-sized and movable options groups, that it was perhaps a puzzle of some kind; yes, it is.</li>

</li>

</ul>


<br>
<br>

<div id="section-KeyBind_Server" class="clear-small"></div>
<h2>KeyBind Server.</h2>
<ul>


<li>KeyBind can create HTML reports of all your activators; HotKeys, Triggers, Sentinels and Schedules.

<p>These are useful, but to take them to the next level, you need to enable KeyBind's web server.

<p>As well as enabling interactive functionality in report pages, you can now enjoy a web version of KeyBind's Config Editor options, with all the same drag-to-rearrange goodies as the original.</li>

<li>KeyBind's server is enabled by default and will spin-up if you request any report, or the web options page (<code>Ctrl+Win+Alt+O</code>).</li>

<li>Hit <code>Ctrl+Win+Alt+Y</code> (as in, "Why?") to see an options dialog with buttons for all your activator reports. Slam the SpaceBar/Enter to see <em>all</em> your reports ("All" is focused on open), or pick an individual report. Reports open in your default web browser.</li>

<li>Note: The App Usage report <em>looks</em> similar, but doesn't actually need KeyBind's web server to function; it all happens in JavaScript (inside the web page), working with your locally saved App Usage data files; this month's usage file being updated once a minute by KeyBind; simply refresh the page for the latest data.</li>

<li>In testing, the server turned out to be so efficient I added an option to have it running all the time; which I do myself; and various editing capabilities have been added to the report pages. If you prefer a web browser for configuring things, KeyBind has you covered.

<li>When keyBind server is enabled, report pages are fully interactive and if the server <em>isn't</em> set to always-on, KeyBind spins it up temporarily to deal with any edits you perform from those pages (via AJAX requests), switching off again after X minutes of inactivity.</li>

<li>You can get all your reports with the server <em>disabled</em>, they just won't be nearly so useful, or as much fun. Also, no web options page, which relies on back-and-forth with KeyBind to function at all.</li>

<li>KeyBind's server also supports sending commands from <em>other</em> apps, if that's your bag, and a full web API exists for your local scripting fun.

<p>See the <a href="https://corz.org/windows/software/KeyBind/KeyBind Server API.php" title="Wanna interact with KeyBind on-the-fly.. go here to find out how" id="link-internal-KeyBind-API-Instructions">KeyBind API page</a> for full details of how to access KeyBind's server; send commands, edit settings, request security tokens, that sort of thing; from <em>any</em> other app or script (yes, you can have your local Python scripts send KeyBind commands).</li>

<li>KeyBind's web server supports security tokens and orgin checking and is designed to operate securely. Aside from the possiblity of malicious software running on your PC sending arbitrary KeyBind commands; in a local setting these settings may be overkill for your usage scenario. So either or both settings can be disabled, if required.

<p>Though note: the mechanisms exist for local apps to request access and use <em>all</em> the security features availble, so there's really no reason to disable them, unless you <em>really</em> need URLs without tokens in them, for some aeshetic reason, which I get.</li>

<li>Your in-progress edits are always remembered. Refresh the page, hit F5, restart KeyBind, or even your PC; your in-progress edits persist until you click "Cancel".</li>


</ul>

<br>
<br>


<div id="section-Scripts" class="clear-small"></div>
<h2>The joy of scripts..</h2>
<ul>

<li>You can chain simple steps into longer jobs (with "**"), or better yet stick them in a <code>.kc</code> script (which is just a plain text list of commands). All your <code>.kc</code> scripts are available from your tray menu</li>

<li><code>.kc</code> scripts can call <em>other</em> <code>.kc</code> scripts, ad infinitum (internal recursion is capped at 256 levels, but if the <code>.kc</code> script command is the <em>last</em> command in your script, there is no limit; i.e. script A can call script B which calls script A, and so on, <em>for ever</em>).</li>

<li>Save reusable jobs as <code>.kc</code> scripts and fire them from a HotKey, Schedule, Window Trigger, Sentinel.. or directly from the KeyBind tray menu.</li>

<li>Use the Recorder to create <code>.kc</code> scripts directly from your actions. Put them on a HotKey and have KeyBind do it for you in future.</li>

<li>Make jobs smart; skip or branch steps based on what is open, what exists, some user input, or whether the last step worked (<code><a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#If">If</a>/<a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#IfNot">IfNot</a></code>..) and more.</li>

<li>Use <code><a href="https://corz.org/windows/software/KeyBind/KeyBind%20@Macros.php#ExplorerSelection"><span class="macro">@ExplorerSelection</span></a></code> to get the full paths of selected Explorer files and folders. A HotKey or <code>.kc</code> script can process each path with <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#ForEach"><code>ForEach()</code></a>, e.g. <code><a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#ForEach">ForEach</a>(<a href="https://corz.org/windows/software/KeyBind/KeyBind%20@Macros.php#ExplorerSelection"><span class="macro">@ExplorerSelection</span></a>|Task)</code>, using <code><a href="https://corz.org/windows/software/KeyBind/KeyBind%20@Macros.php#Item"><span class="macro">@Item</span></a></code> for the current path. The task keeps its captured list even when a dialog changes focus. See the <a href="https://corz.org/windows/software/KeyBind/KeyBind%20@Macros.php#ExplorerSelection">complete examples</a>.</li>

<li>Ask for input mid-job and reuse the answer later; type your new client's name once, KeyBind automatically creates client-specific folders, cover notes, whatever you need. Check out the <code>ShowMe.kc</code> demo script for examples.</li>

<li>KeyBind can remember your user values between runs, so jobs can pick up where they left off; number sequences, last file handled, etc.. All your user variables can be saved at shutdown and reloaded at launch; like KeyBind's running CountDown timers, even rebooting your system won't affect them.</li>

<li>These days I usually just tell my AI to read the KeyBind manual and create me a script to do *whatever*. Automate your automation!</li>

</ul>








<br><br>


<div id="section-On_top" class="clear-small"></div>
<h2>What KeyBind does <em>on top</em> of what it does:</h2>




<p>What? Okay, with all my software I like to push the envelope a bit, introduce new way of doing things, <em>better</em> ways. I get a warm glow when I see inward links from forum posts saying stuff like, "can you please make you app do it the way &lt;insert my app&gt; does it".

<p>KeyBind is no different, and I've added a few new things to the mix, ways we can and <em>will</em> do things; and this time I'm documenting it. Well, at least the bits I remember.

<p>The options tab of KeyBind's "Config Editor" is special in lots of ways. Yes, you can pick up a group by its title and drag it around, change the order, treat options groups as blocks of flowing content, have fun trying to figure out the "perfect layout" puzzle, and so on. But there is a lot more going on here than layout freedom (for you and perhaps more crucially, <em>for me</em>).

<p><strong>YOUR help system</strong>:

<p>Hold down your Ctrl Key. Now you see a different tooltip. Where does that come from? You may ask. The answer is YOUR ini file.

<p>Above every setting, e.g. <code>date_format=@Year-@Mon-@MDay</code> there will be a couple lines of comments (lines with a semicolon at the start), a maximum of three of these will be read by KeyBind and used to provide "alternative" comments; in other words, you can write them yourself.

<p>My comments might make perfect sense to you. Or they may not. If you discover something that works for you, or want to add a note, do it there, and when you hold down the Ctrl key while mousing over some control, you get <em>your</em> version of the tooltip, instead of the default.

<p>I don't have a name for this, but something like "Custom Help" is what we have here.



<p><strong>Click-to-revert/toggle values</strong>:

<p>We all mess up sometimes. Inside a text input a simple <code>Ctrl+Z</code> gets you back; but what if that was one of the other (<em>many</em>) types of settings offered by KeyBind, like a color value? No problem, simply click the <em>label</em>, i.e. the <em>text</em> of that control. I mean, aside from describing the control, what else was it doing?

<p>Click it again to switch back to your messed-up version, for editing.

<p>From now on the label acts as a toggle, switching between your edit and the previous value.








<br><br>
<br><br>

<div id="section-What_KeyBind_doesnt_do" class="clear-small"></div>
<h2>What KeyBind <em>doesn't</em> do:</h2>

<div id="section-Text_Expansion" class="clear-small"></div>
<h4>Typed Abbreviations and Text Expansion</h4>

<p>KeyBind does <em>not</em> watch for typed abbreviations or automatically replace them with longer text. It can insert text with <a href="https://corz.org/windows/software/KeyBind/KeyBind%20User%20Commands.php#Text"><code>Text()</code></a> when you activate a task, for example with a HotKey (<code>Ctrl+Alt+A</code>, a sample HotKey, inserts the current date), but typing <code>:tom</code> is not a KeyBind trigger.

<p>For that job, it's best to use a dedicated text-expansion tool such as <a href="https://espanso.org/">Espanso</a>. I believe dedicated tools are better suited to keyboard-layout and the application-specific behaviour involved in text expansion, which is not a minor job.

<p>Espanso works well; you define an abbreviation and its replacement, for example <code>:tom</code> for &quot;I'll get in touch tomorrow&quot;, and Espanso detects the abbreviation and inserts the replacement as you type.

<p>Espanso and KeyBind can run alongside each other just fine, no configuration required.

<br><br>



<div class="clear-small"></div>

<div class="clear-quarter"></div>
<div id="section-Comments" class="clear-small"></div>

<br><br>
<br><br>

## While I try to keep this Git repo up-to-date, the latest source can always be found [here](https://corz.org/windows/software/KeyBind/)
