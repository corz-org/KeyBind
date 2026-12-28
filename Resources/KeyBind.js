// KeyBindServer version 0.1.167
// App Usage preferences. Package families use Name_publisherId, for example
// OpenAI.Codex_2p2nqsd0c76g0. Excluded families retain separate full-path rows.
// Matching ignores case. These preferences affect reports, not saved data.
const APP_USAGE_GROUP_PACKAGES = true;
const APP_USAGE_PACKAGE_EXCEPTIONS = [];
// KeyBindServer is the shared asynchronous entry point for report controls.
// request(action, body) POSTs text to an explicit server action and returns JSON.
// status() reads the selected timeout without renewing it. Failed transport
// shows busy/unavailable controls and retries reads without repeating Tasks.
const KeyBindServer = (() => {
	const control = document.querySelector('#server-keep-alive');
	if (!control && !document.querySelector('.general-options') && !(window.KeyBindDemo && window.KeyBindDemo.request)) return null;
	const status = document.querySelector('#server-status');
	const command = document.querySelector('footer [data-task]').textContent;
	const taskForms = [...document.querySelectorAll('.server-task')];
	const stateButtons = [...document.querySelectorAll('.report-state-toggle')];
	const newButtons = [...document.querySelectorAll('.report-new')];
	const deleteButtons = [...document.querySelectorAll('.report-delete')];
	const settingButtons = [...document.querySelectorAll('.report-setting-toggle')];
	let lastTaskForm = null;
	const scriptUrl = document.currentScript.src;
	let taskRunning = false;
	const base = location.protocol === 'http:' && location.hostname === '127.0.0.1'
		? new URL('./api/', scriptUrl) : null;
	let expires = null;
	let selected = control?.value;
	let alwaysOn = false;
	const keepAliveTitle = control?.title;
	let stopped = false;
	let disconnected = false;
	let retryAt = 0;
	let refreshing = null;
	const livePage = !!document.querySelector('.general-options,#reportBackToTop');
	let reportUpdatePending = false, liveEvents = null;
	const RETRY_MS = 5000;
	// A transport failure cannot distinguish a busy KeyBind from a stopped
	// listener. Saved report access survives process restarts; revoked access
	// or a non-HTTP page ends recovery. Tasks are never resubmitted.
	function unavailable(expired = false) {
		disconnected = true;
		stopped = expired || !base;
		retryAt = Date.now() + RETRY_MS;
		document.dispatchEvent(new Event('keybind-server-offline'));
		if (control) control.disabled = true;
		setActionButtons();
		if (status) status.textContent = !base ? ` Open this page with ${command} to connect.`
			: stopped ? ` Access was revoked or this page has an invalid token. Run ${command} for a new connection.`
			: ' KeyBind server unavailable. Reconnecting...';
	}
	function display(data) {
		if (!control) return;
		alwaysOn = data.always_on === true;
		const keepAliveRow = document.querySelector('#server');
		if (keepAliveRow) keepAliveRow.hidden = alwaysOn;
		control.disabled = stopped || disconnected || alwaysOn;
		control.title = alwaysOn ? "Always on is enabled. Keep-alive is locked on; disable Always on in KeyBind Options to change it." : keepAliveTitle;
		selected = String(data.minutes);
		control.value = selected;
		expires = data.remaining_ms < 0 ? null : Date.now() + data.remaining_ms;
		status.textContent = expires === null ? (alwaysOn ? ' Server is always on.' : ' (time-out disabled)') : ` ${Math.ceil(data.remaining_ms / 60000)} minutes left`;
	}
	async function send(action, body, method, plainText = false) {
		if (!/^[a-z][a-z-]*(?:\/[1-9][0-9]*)?(?:\?[A-Za-z0-9_,=&%-]*)?$/.test(action)) throw new Error('Invalid KeyBindServer action.');
		let response;
		if (window.KeyBindDemo && window.KeyBindDemo.request) {
			// Static demo pages answer through the bundled demo responder,
			// so a dropped-over KeyBind.js keeps working with no server.
			response = await window.KeyBindDemo.request(new URL('api/' + action, location.href), {method, body: method === 'POST' ? String(body) : undefined});
		} else {
			if (!base) {
				unavailable();
				throw new Error('Open this report using its KeyBind report command.');
			}
			try {
				response = await fetch(new URL(action, base), {
					method, mode: 'same-origin', cache: 'no-store', credentials: 'omit',
					headers: method === 'POST' ? {'Content-Type': 'text/plain;charset=UTF-8'} : {},
					body: method === 'POST' ? String(body) : undefined,
					signal: AbortSignal.timeout(5000)
				});
			} catch (error) {
				unavailable();
				throw error;
			}
		}
		// HTTP errors still confirm reachability; missing old Task results must
		// end their poll after reconnecting, rather than retry as network loss.
		disconnected = false;
		let data;
		try { data = plainText && response.ok ? await response.text() : await response.json(); } catch (error) { throw new Error('Invalid response from KeyBind server.'); }
		if (response.status === 403 && data.error === 'Invalid report token') {
			unavailable(true);
			throw new Error('Access was revoked or this page has an invalid token.');
		}
		if (!response.ok) throw new Error(data.error || `KeyBindServer HTTP ${response.status}`);
		if (disconnected && status) status.textContent = " Connected to KeyBind.";
		disconnected = false;
		stopped = false;
		if (control) control.disabled = alwaysOn;
		setActionButtons();
		return data;
	}
	// Share simultaneous status checks from the retry timer and tab events.
	// The returned promise resolves to status JSON; reads never renew expiry.
	function refresh() {
		if (!refreshing) refreshing = send('status', '', 'GET').then(data => {
			display(data);
			return data;
		}).finally(() => { refreshing = null; });
		return refreshing;
	}
	let optionTaskBusy = false;
	let editorData = null;
	let editorForm = null;
	let editMode = 0;
	const isSentinelForm = form => { const card = form && form.closest('.sentinel-card'); const kind = card && card.dataset.kind; return kind === 'Folder' || kind === 'File'; };
	let caret = [0, 0];
	const toolbar = document.createElement('div');
	toolbar.className = 'report-task-editor';
	toolbar.hidden = true;
	const modeButton = document.createElement('button');
	modeButton.type = 'button';
	modeButton.className = 'report-task-mode';
	const commandChoice = document.createElement('select');
	const saveButton = document.createElement('button');
	saveButton.type = 'button';
	saveButton.textContent = 'Save';
	saveButton.title = 'Save this Task to the existing item in KeyBind.';
	const cancelButton = document.createElement('button');
	cancelButton.type = 'button';
	cancelButton.textContent = 'Cancel';
	cancelButton.title = 'Restore the last confirmed saved Task and close the editing controls.';
	toolbar.append(modeButton, commandChoice, cancelButton, saveButton);
	const historyButton = document.createElement('button');
	historyButton.type = 'button';
	historyButton.className = 'report-task-history-button';
	historyButton.textContent = '\u25BC';
	historyButton.title = 'Choose a Task from KeyBind Task History.';
	historyButton.setAttribute('aria-label', 'Task History');
	historyButton.setAttribute('aria-expanded', 'false');
	const historyMenu = document.createElement('div');
	historyMenu.className = 'report-task-history';
	historyMenu.hidden = true;
	historyMenu.setAttribute('role', 'group');
	historyMenu.setAttribute('aria-label', 'Task History');
	// One task editor overlay for every page, same editor as the inline
	// forms. Option edits and the Playground button configure this form
	// and show it; saving and testing reuse the shared form paths.
	const taskOverlay = document.createElement('div');
	taskOverlay.className = 'report-hotkey-backdrop upper';
	taskOverlay.hidden = true;
	taskOverlay.innerHTML = '<div class="report-hotkey-dialog task-overlay-dialog" role="dialog" aria-modal="true" aria-labelledby="task-overlay-title">' +
		'<h2 id="task-overlay-title">KeyBind Playground</h2>' +
		'<form class="server-task" id="task-overlay-form" aria-label="Task editor"><div class="server-task-row">' +
		'<input type="text" class="server-task-input" id="task-overlay-input" data-kind="task" autocomplete="off" spellcheck="false" aria-label="Task">' +
		'<button class="server-task-run" type="submit" aria-label="Test this Task" title="Run this Task in KeyBind, including any file or application actions it contains. Edits here are not saved to the item.">&#9654;</button></div>' +
		'<output class="server-task-result" role="status" aria-live="polite"></output></form></div>';
	document.body.appendChild(taskOverlay);
	const overlayForm = taskOverlay.querySelector('#task-overlay-form');
	const overlayInput = taskOverlay.querySelector('#task-overlay-input');
	const overlayTitle = taskOverlay.querySelector('#task-overlay-title');
	let taskOverlayReturn = null;
	function openTaskOverlay({title, option = '', value = '', fallback = '', returnTo = null}) {
		if (taskRunning || stopped || disconnected) return;
		overlayTitle.textContent = title;
		overlayForm.dataset.option = option;
		overlayInput.dataset.key = option;
		const draft = option ? storeGet('keybind-option|' + option) : storeGet(taskDraftKey(overlayForm));
		overlayInput.value = draft !== undefined ? draft : value;
		overlayInput.defaultValue = fallback;
		overlayInput.title = option ? 'Edit this Task. Save writes the setting; Cancel restores its saved value.' : 'Edit and test a Task without saving it to an item.';
		overlayForm.querySelector('.server-task-result').textContent = '';
		taskOverlayReturn = returnTo && document.contains(returnTo) ? returnTo : null;
		showEditor(overlayForm);
		taskOverlay.hidden = false;
		overlayInput.focus();
	}
	function closeTaskOverlay() {
		taskOverlay.hidden = true;
		if (taskOverlayReturn) { taskOverlayReturn.focus(); taskOverlayReturn = null; }
	}
	taskOverlay.addEventListener('mousedown', event => { if (event.target === taskOverlay) closeTaskOverlay(); });
	taskForms.push(overlayForm);
	const playgroundOpen = document.querySelector('#server-playground-open');
	if (playgroundOpen) {
		playgroundOpen.addEventListener('mousedown', event => event.preventDefault());
		playgroundOpen.addEventListener('click', () => openTaskOverlay({title: 'KeyBind Playground', returnTo: playgroundOpen}));
	}

	function taskControl(form) {
		if (form && form.dataset.option) return form.dataset.option;
		if (form && form.dataset.control) return form.dataset.control;
		return form.closest('.sentinel-card')?.querySelector('.report-state-toggle')?.dataset.control || '';
	}
	function taskInput(form = editorForm) {
		return form?.querySelector('.server-task-input');
	}
	function editorLists() {
		if (!editorData) editorData = send('editor', '', 'GET').catch(error => {
			editorData = null;
			throw error;
		});
		return editorData;
	}
	function editorButtons() {
		const input = taskInput();
		const busy = taskRunning || stopped || disconnected || optionTaskBusy;
		if (input && editorForm.dataset.option) syncTaskDraft(editorForm, input);
		saveButton.disabled = busy || !input || input.value === input.defaultValue;
		cancelButton.disabled = busy || !input;
		modeButton.disabled = commandChoice.disabled = historyButton.disabled = busy;
	}
	function closeHistory() {
		historyMenu.hidden = true;
		historyButton.setAttribute('aria-expanded', 'false');
	}
	async function fillEditorChoices() {
		const form = editorForm;
		try {
			const data = await editorLists();
			if (editorForm !== form) return;
			const modeNames = ['Add Commands:', 'Add @Macro:', 'Add Special:'];
			modeButton.textContent = modeNames[editMode];
			modeButton.title = ['Switch to @Macros.', 'Switch to Special.', 'Switch to commands.'][editMode];
			commandChoice.setAttribute('aria-label', editMode === 0 ? 'Add Commands' : modeNames[editMode].slice(0, -1));
			commandChoice.title = editMode === 1 ? 'Insert a @Macro at the caret, replacing selected text.' : (editMode === 2 ? 'Append a Sentinel command example to this Task.' : 'Append a command example to this Task.');
			commandChoice.replaceChildren(new Option(editMode === 0 ? 'Choose a command...' : (editMode === 1 ? 'Choose a @Macro...' : 'Choose a special...'), ''));
			const choices = editMode === 1 ? data.macros.map(value => [value, value]) : (editMode === 2 ? data.special : data.commands);
			for (const [name, example] of choices) commandChoice.add(new Option(name, example));
			const wrap = inputWrap(form);
			historyButton.hidden = !data.history_enabled;
			wrap.classList.toggle('has-history', data.history_enabled);
			historyMenu.replaceChildren();
			for (const task of data.history) {
				const button = document.createElement('button');
				button.type = 'button';
				button.textContent = task;
				button.title = task;
				button.addEventListener('click', () => {
					const input = taskInput();
					input.value = task;
					closeHistory();
					input.focus();
					input.setSelectionRange(task.length, task.length);
					editorButtons();
				});
				historyMenu.append(button);
			}
			if (!data.history.length) {
				const empty = document.createElement('span');
				empty.textContent = 'Task History is empty.';
				historyMenu.append(empty);
			}
			editorButtons();
		} catch (error) {
			if (form.dataset.option) form.dispatchEvent(new CustomEvent('option-message', {bubbles: true, detail: error.message}));
			else form.querySelector('.server-task-result').textContent = error.message;
		}
	}
	function inputWrap(form) {
		const input = taskInput(form);
		let wrap = input.parentElement;
		if (!wrap.classList.contains('report-task-input-wrap')) {
			wrap = document.createElement('div');
			wrap.className = 'report-task-input-wrap';
			input.before(wrap);
			wrap.append(input);
		}
		return wrap;
	}
	function showEditor(form) {
		if (taskRunning || stopped || disconnected) return;
		if (editorForm !== form) {
			editMode = isSentinelForm(form) ? 2 : 0;
			closeHistory();
			if (editorForm) inputWrap(editorForm).classList.remove('has-history');
			editorForm = form;
			form.prepend(toolbar);
			inputWrap(form).append(historyButton, historyMenu);
			const input = taskInput();
			caret = [input.selectionStart, input.selectionEnd];
		}
		toolbar.hidden = false;
		saveButton.hidden = cancelButton.hidden = !taskControl(form);
		editorButtons();
		fillEditorChoices();
	}
	modeButton.addEventListener('click', () => {
		editMode = (editMode + 1) % (isSentinelForm(editorForm) ? 3 : 2);
		fillEditorChoices();
	});
	commandChoice.addEventListener('change', () => {
		const example = commandChoice.value;
		if (!example || !editorForm) return;
		const input = taskInput();
		let start;
		let end;
		if (editMode === 1) {
			input.value = input.value.slice(0, caret[0]) + example + input.value.slice(caret[1]);
			start = end = caret[0] + example.length;
		} else {
			input.value += (input.value ? '**' : '') + example;
			end = input.value.length - 1;
			start = input.value.lastIndexOf('(') + 1;
			if (start === 0 || start >= end) start = end = input.value.length;
		}
		input.focus();
		input.setSelectionRange(start, end);
		caret = [start, end];
		commandChoice.value = '';
		editorButtons();
	});
	historyButton.addEventListener('click', () => {
		historyMenu.hidden = !historyMenu.hidden;
		historyButton.setAttribute('aria-expanded', String(!historyMenu.hidden));
	});
	// An open Task history closes on any outside click or Escape. Clicks on
	// the chevron or inside the menu are left to their own handlers.
	document.addEventListener('click', event => {
		if (!historyMenu.hidden && !historyMenu.contains(event.target) && !historyButton.contains(event.target)) closeHistory();
	});
	document.addEventListener('keydown', event => {
		if (event.key !== 'Escape') return;
		if (!historyMenu.hidden) closeHistory();
		else if (!taskOverlay.hidden) closeTaskOverlay();
	});
	cancelButton.addEventListener('click', () => {
		const input = taskInput();
		input.value = input.defaultValue;
		clearTaskDraft(editorForm);
		if (editorForm === overlayForm) closeTaskOverlay();
		else if (editorForm.dataset.option) editorForm.dispatchEvent(new CustomEvent('option-message', {bubbles: true, detail: ''}));
		else editorForm.querySelector('.server-task-result').textContent = '';
		toolbar.hidden = true;
		closeHistory();
		historyButton.hidden = true;
		inputWrap(editorForm).classList.remove('has-history');
		editorForm = null;
		editorButtons();
	});
	saveButton.addEventListener('click', async () => {
		const form = editorForm;
		const input = taskInput(form);
		const output = form.querySelector('.server-task-result');
		if (taskRunning || stopped || disconnected || optionTaskBusy || !taskControl(form)) return;
		if (form.dataset.option) {
			input.dispatchEvent(new Event('option-task-save'));
			return;
		}
		if (!input.value.trim() || /[\x00\r\n]/.test(input.value) || new TextEncoder().encode(input.value).length > 4096) {
			output.textContent = 'Enter a single-line Task of at most 4096 UTF-8 bytes.';
			return;
		}
		const original = input.defaultValue;
		const replacement = input.value;
		const body = `${form.dataset.generation}|${taskControl(form)}|${original.length}|${original}${replacement}`;
		if (new TextEncoder().encode(body).length > 12288) {
			output.textContent = 'The original and replacement Tasks exceed the report save request limit.';
			return;
		}
		taskRunning = true;
		input.readOnly = true;
		closeHistory();
		setActionButtons();
		output.textContent = 'Saving Task...';
		try {
			const result = await runAction('save', body, () => {});
			if (!result.saved || result.error) throw new Error(result.message || 'KeyBind rejected the Task save.');
			input.defaultValue = replacement;
			clearTaskDraft(form);
			output.textContent = 'Task saved';
			setTimeout(() => { if (output.textContent === 'Task saved') output.textContent = ''; }, 3000);
			editorData = null;
		} catch (error) {
			output.textContent = stopped || disconnected
				? 'Connection lost. The Task may have been saved. Refresh the report to verify; the save has not been repeated.' : error.message;
		} finally {
			taskRunning = false;
			input.readOnly = false;
			setActionButtons();
			if (!stopped && !disconnected) refresh().catch(() => {});
		}
	});
	document.addEventListener('focusin', event => {
		if (editorForm && !editorForm.contains(event.target)) {
			toolbar.hidden = true;
			closeHistory();
		}
	});
	for (const form of taskForms) {
		form.addEventListener('submit', runTask);
		const input = taskInput(form);
		input.title = form.dataset.option ? 'Edit this Task. Save writes the setting; Cancel restores its saved value.' : taskControl(form) ? 'Edit this Task. Save updates this item; the play button tests without saving.' : 'Edit and test a Task without saving it to an item.';
		input.addEventListener('focus', () => showEditor(form));
		for (const event of ['select', 'keyup', 'click']) input.addEventListener(event, () => {
			if (editorForm === form) caret = [input.selectionStart, input.selectionEnd];
		});
		input.addEventListener('input', () => {
			syncTaskDraft(form, input);
			editorButtons();
		});
		form.addEventListener('focusin', () => { lastTaskForm = form; });
	}
	for (const form of taskForms) {
		const input = taskInput(form);
		const draft = readTaskDraft(form);
		if (draft !== undefined && draft !== input.defaultValue) input.value = draft;
	}
	const api = Object.freeze({request: (action, body = '', method = 'POST') => send(action, body, method), status: refresh,
		runAction, editTask: showEditor, editOverlay: openTaskOverlay, closeOverlay: closeTaskOverlay, busy: () => taskRunning, optionBusy: busy => { optionTaskBusy = busy; editorButtons(); }, defineSource: id => send(`define-source/${id}`, '', 'GET', true), connection: () => ({disconnected, stopped})});
	if (!control) {connectEvents();return api;}
	control.addEventListener('change', async () => {
		control.disabled = true;
		try {
			display(await send('keep-alive', control.value, 'POST'));
		} catch (error) {
			control.value = selected;
			if (!stopped && !disconnected) status.textContent = ` ${error.message}`;
		} finally {
			control.disabled = stopped || disconnected || alwaysOn;
		}
	});

	// Tests and explicit saves share one action queue. Neither request is
	// repeated automatically after losing its connection.
	// localStorage never throws to callers; private browsing keeps edits in
	// memory only. Task inputs share the same store so a full page load can
	// restore every unsaved value below.
	function storeGet(key) {
		try { const v = localStorage.getItem(key); return v === null ? undefined : v; } catch (error) { return undefined; }
	}
	function storeSet(key, value) {
		try { localStorage.setItem(key, value); } catch (error) {}
	}
	function storeDel(key) {
		try { localStorage.removeItem(key); } catch (error) {}
	}
	function cardHead(card) {
		return card ? card.dataset.kind + '|' + card.dataset.scope + '|' + card.querySelector('h2').textContent : '';
	}
	function draftKey(button) {
		// Captured on first use while the button is still attached. Opening
		// an editor detaches its button, after which closest() is null and a
		// recomputed key would miss the stored draft after a page load.
		if (button._draftKey === undefined) button._draftKey = 'keybind-draft|' + cardHead(button.closest('.sentinel-card')) + '|' + button.dataset.setting + '|' + (button.dataset.group || '');
		return button._draftKey;
	}
	function readDraft(button) {
		if (button._draft !== undefined) return button._draft;
		return storeGet(draftKey(button));
	}
	function writeDraft(button, value) {
		button._draft = value;
		storeSet(draftKey(button), value);
	}
	function clearDraft(button) {
		delete button._draft;
		storeDel(draftKey(button));
	}
	function taskDraftKey(form) {
		if (form.dataset.option) return 'keybind-option|' + form.dataset.option;
		const card = form.closest('.sentinel-card');
		return 'keybind-task-draft|' + (card ? cardHead(card) : 'playground') + '|' + (form.dataset.control || '') + '|' + (form.getAttribute('aria-label') || '');
	}
	function readTaskDraft(form) {
		return storeGet(taskDraftKey(form));
	}
	function clearTaskDraft(form) {
		storeDel(taskDraftKey(form));
	}
	function syncTaskDraft(form, input) {
		if (input.value === input.defaultValue) storeDel(taskDraftKey(form));
		else storeSet(taskDraftKey(form), input.value);
	}
	function syncTitle(button) {
		if (!button.dataset.liveTitle && button.title) button.dataset.liveTitle = button.title;
		if (!(stopped || disconnected)) { button.title = button.dataset.liveTitle || button.title; return; }
		button.title = 'KeyBind server is currently unavailable.\n' + (serverOff ? 'Server was disabled when this report was generated. Enable the KeyBind server for interactive reports.'
			: 'This report connection has expired or is unavailable. Run ' + command + ' to reconnect.');
	}
	function setActionButtons() {
		editorButtons();
		flushReportUpdate();
		const refreshButton = document.querySelector('#refresh');
		if (refreshButton) refreshButton.disabled = taskRunning;
		for (const button of document.querySelectorAll('.option-action')) button.disabled = stopped || disconnected || taskRunning;
		if (!control) return;
		for (const button of deleteButtons) { button.disabled = stopped || disconnected || taskRunning; syncTitle(button); }
		for (const button of settingButtons) { button.disabled = stopped || disconnected || taskRunning; syncTitle(button); }
		for (const input of document.querySelectorAll('.report-grace-input')) input.disabled = stopped || disconnected || taskRunning;
		for (const button of document.querySelectorAll('.report-edit')) { button.disabled = stopped || disconnected || taskRunning; syncTitle(button); }
		for (const button of document.querySelectorAll('.report-setting-text')) { button.disabled = stopped || disconnected || taskRunning; syncTitle(button); }
		for (const button of newButtons) { button.disabled = stopped || disconnected || taskRunning; syncTitle(button); }
		for (const form of taskForms) {
			const button = form.querySelector('.server-task-run');
			if (!button) continue;
			button.disabled = stopped || disconnected || taskRunning;
			button.textContent = "\u25B6";
			button.setAttribute('aria-busy', String(disconnected && !stopped));
			syncTitle(button);
		}
		for (const button of stateButtons) {
			button.disabled = stopped || disconnected || taskRunning;
			const enabled = button.getAttribute('aria-pressed') === 'true';
			button.title = (stopped || disconnected)
				? 'KeyBind server is currently unavailable.\n' + (serverOff ? 'Server was disabled when this report was generated. Enable the KeyBind server for interactive reports.'
					: 'This report connection has expired or is unavailable. Run ' + command + ' to reconnect.')
				: `${enabled ? 'Enabled' : 'Disabled'} in the saved configuration. ` + (taskRunning ? 'Wait for the pending report action to finish.' :
				`Click to ${enabled ? 'disable' : 'enable'} this item and save the change.${enabled ? '' : ' KeyBind checks for conflicts before enabling it.'}`);
		}
	}
	// Submit an action once, then poll fast until its reply arrives; every other
	// poll keeps its regular interval. The shared queue prevents state changes
	// from interrupting a running Task.
	async function runAction(action, body, progress) {
		if (action === 'task' && document.querySelector('.general-options')) action = 'options-task';
		let result = await send(action, body, 'POST');
		const id = result.id;
		let offlineSince = 0;
		while (['queued', 'ready', 'running'].includes(result.state)) {
			if (progress) progress(result.state, disconnected);
			await new Promise(resolve => setTimeout(resolve, 250));
			if (stopped) throw new Error('This report connection has expired.');
			try {
				result = await send(`task/${id}`, '', 'GET');
				offlineSince = 0;
			} catch (error) {
				if (!disconnected || stopped) {
					if (error && error.message === 'Task result is unavailable') throw new Error('The Task result is unavailable. Refresh to verify; the action was not repeated.');
					throw error;
				}
				if (!offlineSince) offlineSince = Date.now();
				if (Date.now() - offlineSince > 15000) throw new Error('KeyBind server is unavailable');
			}
		}
		return result;
	}
	// Confirm persisted state before updating matching cards, counts or filters.
	// A failed or uncertain change keeps the last confirmed state visible.
	async function changeState(event) {
		if (taskRunning || stopped || disconnected) return;
		const button = event.currentTarget;
		const output = button.closest('.report-state').querySelector('.report-state-result');
		const enabled = button.getAttribute('aria-pressed') !== 'true';
		taskRunning = true;
		setActionButtons();
		button.setAttribute('aria-busy', 'true');
		output.textContent = enabled ? 'Enabling...' : 'Disabling...';
		try {
			const result = await runAction('state', `${button.dataset.control}|${enabled ? 1 : 0}`, (_, unavailable) => {
				if (unavailable) output.textContent = 'KeyBind server is busy or offline. Waiting for confirmation...';
			});
			if (result.state !== 'returned' || typeof result.enabled !== 'boolean') {
				throw new Error(result.message || 'KeyBind rejected the state change. Refresh the report and check this item in the Config Editor.');
			}
			const next = result.enabled ? 'Enabled' : 'Disabled';
			for (const matching of stateButtons.filter(item => item.dataset.control === button.dataset.control)) {
				const section = matching.closest('.sentinel-card');
				const previous = section.dataset.state;
				if (previous !== next) {
					for (const [name, delta] of [[previous, -1], [next, 1]]) {
						const total = document.querySelector(`[data-count="${name}"] strong`);
						if (total) total.textContent = String(Number(total.textContent) + delta);
					}
				}
				section.dataset.state = next;
				matching.textContent = next;
				matching.setAttribute('aria-pressed', String(result.enabled));
			}
			output.textContent = '';
			document.dispatchEvent(new Event('report-state-change'));
		} catch (error) {
			output.textContent = stopped || disconnected
				? 'Connection lost. The state may have changed. The request has not been repeated; refresh the report to verify.' : error.message;
		} finally {
			taskRunning = false;
			button.setAttribute('aria-busy', 'false');
			setActionButtons();
			if (!stopped && !disconnected) refresh().catch(() => {});
		}
	}
	for (const button of stateButtons) button.addEventListener('click', changeState);
	// Remove cards only after the existing KeyBind control confirms deletion.
	// A cancelled confirmation sends no request; transport failures never retry.
	async function deleteItem(event) {
		if (taskRunning || stopped || disconnected) return;
		const button = event.currentTarget;
		const card = button.closest('.sentinel-card');
		const name = card.querySelector('h2').textContent;
		if (!window.confirm(`Delete "${name}" from KeyBind?`)) return;
		const output = card.querySelector('.report-state-result');
		taskRunning = true;
		setActionButtons();
		button.setAttribute('aria-busy', 'true');
		card.classList.add('report-deleting');
		card.setAttribute('aria-busy', 'true');
		output.textContent = 'Deleting...';
		try {
			const result = await runAction('delete', `${button.dataset.generation}|${button.dataset.control}`, (_, unavailable) => {
				if (unavailable) output.textContent = 'KeyBind server is busy or offline. Waiting for confirmation...';
			});
			if (result.state !== 'returned' || result.deleted !== true) {
				throw new Error(result.message || 'KeyBind rejected the deletion. Refresh the report to check this item.');
			}
			for (const matching of deleteButtons.filter(item => item.dataset.control === button.dataset.control)) {
				const section = matching.closest('.sentinel-card');
				if (section.contains(lastTaskForm)) lastTaskForm = document.querySelector('#server-playground .server-task');
				if (section.contains(editorForm)) {
					closeHistory();
					toolbar.hidden = true;
					editorForm = null;
				}
				section.remove();
			}
			const remaining = [...document.querySelectorAll('.sentinel-card')];
			const totals = {HotKeys: remaining.length, Sentinels: remaining.length, Schedules: remaining.length, Triggers: remaining.length,
				Scopes: new Set(remaining.map(section => section.dataset.scope)).size};
			for (const section of remaining) {
				const kind = {Folder: 'Folders', File: 'Files'}[section.dataset.kind] || section.dataset.kind;
				for (const label of [kind, section.dataset.state]) totals[label] = (totals[label] || 0) + 1;
			}
			for (const total of document.querySelectorAll('[data-count]')) {
				total.querySelector('strong').textContent = String(totals[total.dataset.count] || 0);
			}
			document.dispatchEvent(new Event('report-state-change'));
		} catch (error) {
			output.textContent = stopped || disconnected
				? 'Connection lost. The item may have been deleted. The request has not been repeated; refresh the report to verify.' : error.message;
		} finally {
			taskRunning = false;
			button.setAttribute('aria-busy', 'false');
			card.classList.remove('report-deleting');
			card.removeAttribute('aria-busy');
			setActionButtons();
			if (!stopped && !disconnected) refresh().catch(() => {});
		}
	}
	for (const button of deleteButtons) {
		button.addEventListener('click', deleteItem);
		const card = button.closest('.sentinel-card');
		const heading = card.querySelector('h2');
		const hotkeyEdit = card.querySelector('.report-edit:not([data-link])');
		heading.style.cursor = 'pointer';
		heading.tabIndex = 0;
		heading.title = hotkeyEdit ? 'Edit this HotKey binding.' : 'Click to rename this item.';
		heading.addEventListener('keydown', event => {
			if (event.target !== heading || !['Enter', ' '].includes(event.key)) return;
			event.preventDefault();
			heading.click();
		});
		heading.addEventListener('click', event => {
			if (event.target !== heading || button.disabled || document.querySelector('.report-rename-input')) return;
			if (hotkeyEdit) {hotkeyEdit.click();return;}
			const original = heading.textContent;
			const output = card.querySelector('.report-state-result');
			const input = document.createElement('input');
			input.type = 'text';
			input.className = 'report-rename-input';
			input.style.maxWidth = '100%';
			input.value = original;
			input.setAttribute('aria-label', 'New item name');
			const label = document.createElement('span');
			label.hidden = true;
			label.textContent = original;
			const cancel = document.createElement('button');
			cancel.type = 'button';
			cancel.className = 'option-action';
			cancel.textContent = 'Cancel';
			heading.replaceChildren(label, input);
			button.before(cancel);
			input.focus();input.select();
			const renameEvents = new AbortController();
			const close = () => {
				renameEvents.abort();
				cancel.remove();
				heading.textContent = original;
				output.textContent = '';
				flushReportUpdate();
			};
			cancel.addEventListener('click', () => {close();heading.focus();});
			heading.parentElement.addEventListener('focusout', event => {
				if (event.target !== input && event.target !== cancel) return;
				if (event.relatedTarget === input || event.relatedTarget === cancel) return;
				if (!input.disabled && !input.validationMessage && input.isConnected) close();
			}, {signal: renameEvents.signal});
			input.addEventListener('input', () => {
				input.setCustomValidity('');
				output.textContent = '';
			});
			input.addEventListener('keydown', async event => {
				if (input.disabled) return;
				if (event.key !== 'Enter') return;
				event.preventDefault();
				const name = input.value.trim();
				if (!name) {input.setCustomValidity('Enter a name.');output.textContent = input.validationMessage;return;}
				if (name === original) {close();heading.focus();return;}
				if (taskRunning || stopped || disconnected) return;
				taskRunning = true;
				input.disabled = true;
				cancel.disabled = true;
				setActionButtons();
				output.textContent = 'Saving...';
				try {
					const result = await runAction('rename', `${button.dataset.generation}|${button.dataset.control}|${name}`);
					if (result.state !== 'returned' || !result.updated) throw new Error(result.message || 'KeyBind rejected the rename.');
					renameEvents.abort();
					cancel.remove();
					heading.textContent = name;
					reloadAfterChange();
				} catch (error) {
					input.setCustomValidity(error.message);
					output.textContent = error.message;
					input.disabled = false;
					cancel.disabled = false;
					input.focus();
				} finally {
					taskRunning = false;
					setActionButtons();
				}
			});
		});
	}
	// Open the desktop creation wizard for this report through one server Task.
	// The wizard runs in KeyBind; its result returns when the dialog closes,
	// then the report reloads with filters kept so the new item appears.
	async function runNewItem(event) {
		const button = event.currentTarget;
		if (taskRunning || stopped || disconnected) return;
		taskRunning = true;
		setActionButtons();
		button.setAttribute('aria-busy', 'true');
		try {
			const result = await runAction('task', button.dataset.command);
			if (!result || result.state !== 'returned') throw new Error((result && result.message) || 'KeyBind did not run the wizard. Refresh the report and try again.');
			const refreshControl = document.querySelector('#refresh');
			if (refreshControl) refreshControl.click();
		} catch (error) {
			if (status && !stopped && !disconnected) status.textContent = ` ${error.message}`;
		} finally {
			taskRunning = false;
			button.setAttribute('aria-busy', 'false');
			setActionButtons();
		}
	}
	for (const button of newButtons) button.addEventListener('click', runNewItem);
	async function runTask(event) {
		event.preventDefault();
		if (!event.currentTarget.querySelector('.server-task-run')) return;
		if (taskRunning || stopped || disconnected) return;
		const form = event.currentTarget;
		const taskInput = form.querySelector('.server-task-input');
		const taskResult = form.querySelector('.server-task-result');
		lastTaskForm = form;
		const task = taskInput.value;
		if (!task.trim()) {
			taskResult.textContent = 'First type something in here!';
			taskInput.focus();
			return;
		}
		if (new TextEncoder().encode(task).length > 4096) {
			taskResult.textContent = 'The Task exceeds the 4096-byte report request limit.';
			return;
		}
		taskRunning = true;
		setActionButtons();
		taskInput.readOnly = true;
		taskResult.textContent = 'Sending Task to KeyBind...';
		try {
			const result = await runAction('task', task, (state, unavailable) => {
				taskResult.textContent = unavailable ? 'KeyBind server is busy or offline. Waiting for this Task result...'
					: state === 'running' ? 'Running in KeyBind...' : 'Queued for KeyBind...';
			});
			if (result.state === 'skipped') {
				taskResult.textContent = 'KeyBind did not start this Task.';
			} else {
				taskResult.textContent = `${result.state === 'waiting' ? 'Waiting in KeyBind; initial call returned' : 'Returned'} (${result.type}): ${result.value}${result.truncated ? '\nReturn text truncated to 4096 characters.' : ''}`;
			}
		} catch (error) {
			taskResult.textContent = stopped || disconnected ? 'Connection lost. The Task may have run or may still be running. It has not been submitted again.' : error.message;
		} finally {
			taskRunning = false;
			taskInput.readOnly = false;
			setActionButtons();
			if (!stopped && !disconnected) refresh().catch(() => {});
		}
	}
	// Flag buttons share the action queue. Grace edits show their help only
	// while focused, then save on blur; Escape restores the confirmed value.
	function settingLabel(button) {
		return button.closest('dd').previousElementSibling.textContent;
	}
	async function saveSetting(button, value) {
		if (taskRunning || stopped || disconnected) return;
		const output = button.parentElement.querySelector('.report-setting-result');
		const identity = button.closest('.sentinel-card').querySelector('.report-state-toggle').dataset.control;
		taskRunning = true;
		setActionButtons();
		output.textContent = 'Saving...';
		try {
			const result = await runAction('setting', `${button.dataset.generation}|${identity}|${button.dataset.setting}|${value}`, () => {});
			if (!result.updated || result.error) throw new Error(result.message || 'KeyBind rejected the setting change.');
			if (button.dataset.setting === 'grace') {
				button.dataset.value = result.setting_value;
				button.textContent = result.setting_value || 'None';
			} else {
				const enabled = result.setting_value.toLowerCase() === 'true';
				button.dataset.value = enabled ? '1' : '0';
				button.textContent = enabled ? 'Yes' : 'No';
				button.setAttribute('aria-pressed', String(enabled));
			}
			clearDraft(button);
			const rawLabel = [...button.closest('.sentinel-card').querySelectorAll('dt')].find(label => label.textContent === 'Trigger');
			if (rawLabel && result.raw !== undefined) rawLabel.nextElementSibling.textContent = result.raw;
			output.textContent = 'Saved';
			setTimeout(() => { if (output.textContent === 'Saved') output.textContent = ''; }, 3000);
		} catch (error) {
			output.textContent = stopped || disconnected
				? 'Connection lost. The setting may have changed. Refresh to verify; the request has not been repeated.' : error.message;
		} finally {
			taskRunning = false;
			setActionButtons();
			if (!stopped && !disconnected) refresh().catch(() => {});
		}
	}
	function editGrace(button) {
		if (taskRunning || stopped || disconnected) return;
		button.parentElement.querySelector('.report-setting-result').textContent = '';
		const input = document.createElement('input');
		input.type = 'text';
		input.className = 'report-grace-input';
		const draft = readDraft(button);
		input.value = draft !== undefined ? draft : button.dataset.value;
		input.placeholder = 'None';
		input.setAttribute('aria-label', 'Grace period');
		const help = document.createElement('span');
		help.className = 'report-grace-help';
		help.textContent = 'Seconds by default; s, m, h or d. Empty or 0 removes the grace period.';
		input.addEventListener('input', () => writeDraft(button, input.value));
		input.addEventListener('blur', () => {
			const value = input.value.trim().toLowerCase();
			input.replaceWith(button);
			help.remove();
			if (value !== button.dataset.value) saveSetting(button, value);
			else clearDraft(button);
		}, {once:true});
		input.addEventListener('keydown', event => {
			if (event.key === 'Enter' || event.key === 'Escape') {
				event.preventDefault();
				if (event.key === 'Escape') input.value = button.dataset.value;
				input.blur();
				button.focus();
			}
		});
		button.replaceWith(input);
		input.after(help);
		input.focus();
		input.select();
	}

	async function editTextSetting(button) {
		if (taskRunning || stopped || disconnected) return;
		const card = button.closest('.sentinel-card');
		if (!card) return;
		const identity = card.querySelector('.report-state-toggle').dataset.control;
		const generation = button.dataset.generation;
		const setting = button.dataset.setting;
		const group = button.dataset.group || '';
		const output = button.parentElement.querySelector('.report-setting-result');
		output.textContent = '';
		if (setting === 'time' || setting === 'date') {
			editScheduleSetting(button, identity, generation, setting, output);
			return;
		}
		const editor = document.createElement('span');
		editor.className = 'report-setting-edit';
		const input = document.createElement('input');
		input.type = 'text';
		const draft = readDraft(button);
		input.value = draft !== undefined ? draft : button.dataset.value;
		input.setAttribute('aria-label', 'New value for ' + settingLabel(button).toLowerCase());
		input.addEventListener('input', () => writeDraft(button, input.value));
		const save = document.createElement('button');
		save.type = 'button';
		save.textContent = 'Save';
		const cancel = document.createElement('button');
		cancel.type = 'button';
		cancel.textContent = 'Cancel';
		let browse = null;
		if (setting === 'target') {
			browse = document.createElement('button');
			browse.type = 'button';
			browse.textContent = 'Browse...';
			browse.title = 'Choose the target folder or file on this PC.';
			editor.append(input, browse, save, cancel);
		} else {
			editor.append(input, save, cancel);
		}
		button.replaceWith(editor);
		editor._originButton = button;
		input.focus();
		input.select();
		cancel.addEventListener('click', () => {
			clearDraft(button);
			editor.replaceWith(button);
			output.textContent = '';
			button.focus();
		}, {once:true});
		if (browse) browse.addEventListener('click', async () => {
			browse.disabled = save.disabled = cancel.disabled = true;
			taskRunning = true;
			setActionButtons();
			output.textContent = 'Choose the target on your desktop...';
			try {
				const result = await runAction('browse', `${generation}|${identity}`, () => {});
				if (result.value) {
					input.value = result.value;
					writeDraft(button, result.value);
					input.focus();
					input.select();
					output.textContent = '';
				} else {
					output.textContent = '';
				}
			} catch (error) {
				output.textContent = stopped || disconnected ? 'Connection lost. The setting may have changed. Refresh to verify; the request has not been repeated.' : error.message;
			} finally {
				taskRunning = false;
				browse.disabled = save.disabled = cancel.disabled = false;
				setActionButtons();
				if (!stopped && !disconnected) refresh().catch(() => {});
			}
		}, {once:true});
		save.addEventListener('click', async () => {
			const value = input.value;
			save.disabled = cancel.disabled = true;
			if (browse) browse.disabled = true;
			taskRunning = true;
			setActionButtons();
			output.textContent = 'Saving...';
			try {
				const extra = group ? '|' + group : '';
				const result = await runAction('sentinel', `${generation}|${identity}|${setting}${extra}|${value}`, () => {});
				if (!result.updated) throw new Error(result.message || 'KeyBind rejected the setting change.');
				button.dataset.value = result.setting_value;
				clearDraft(button);
				button.textContent = result.setting_value === '' ? '(empty)' : result.setting_value;
				output.textContent = 'Saved';
				setTimeout(() => { if (output.textContent === 'Saved') output.textContent = ''; }, 3000);
			} catch (error) {
				output.textContent = stopped || disconnected ? 'Connection lost. The setting may have changed. Refresh to verify; the request has not been repeated.' : error.message;
			} finally {
				taskRunning = false;
				editor.replaceWith(button);
				setActionButtons();
				if (!stopped && !disconnected) refresh().catch(() => {});
			}
		}, {once:true});
	}
	// Edit one schedule Time or Date value with a picker matching its shape.
	// Reads the button value, card control ID, generation, setting name and
	// result output; hour/minute/am-pm selects plus a Now button edit time
	// while a date input edits dates. Save posts api/schedule and shows the
	// verified saved text; Cancel restores the button. Drafts persist across
	// reloads like other report editors. Called only from editTextSetting.
	async function editScheduleSetting(button, identity, generation, setting, output) {
		const editor = document.createElement('span');
		editor.className = 'report-setting-edit';
		const save = document.createElement('button');
		save.type = 'button';
		save.textContent = 'Save';
		const cancel = document.createElement('button');
		cancel.type = 'button';
		cancel.textContent = 'Cancel';
		let readValue, focusControl;
		if (setting === 'time') {
			const match = /^(0?[1-9]|1[0-2]):([0-5][0-9])(am|pm)$/i.exec(readDraft(button) ?? button.dataset.value) || [];
			const hour = document.createElement('select');
			hour.setAttribute('aria-label', 'Hour');
			for (let h = 1; h <= 12; h++) hour.append(new Option(String(h), String(h), false, h === Number(match[1] || 9)));
			const minute = document.createElement('select');
			minute.setAttribute('aria-label', 'Minute');
			for (let m = 0; m < 60; m++) minute.append(new Option(String(m).padStart(2, '0'), String(m).padStart(2, '0'), false, String(m).padStart(2, '0') === (match[2] || '00')));
			const ampm = document.createElement('select');
			ampm.setAttribute('aria-label', 'am or pm');
			for (const ap of ['am', 'pm']) ampm.append(new Option(ap, ap, false, ap === (match[3] || 'am').toLowerCase()));
			const now = document.createElement('button');
			now.type = 'button';
			now.textContent = 'Now';
			now.title = 'Set the current time.';
			readValue = () => `${hour.value}:${minute.value}${ampm.value}`;
			for (const select of [hour, minute, ampm]) select.addEventListener('change', () => writeDraft(button, readValue()));
			now.addEventListener('click', () => {
				const current = new Date();
				hour.value = String(current.getHours() % 12 || 12);
				minute.value = String(current.getMinutes()).padStart(2, '0');
				ampm.value = current.getHours() < 12 ? 'am' : 'pm';
				writeDraft(button, readValue());
				hour.focus();
			});
			editor.append(hour, document.createTextNode(':'), minute, ampm, now, save, cancel);
			focusControl = hour;
		} else {
			const input = document.createElement('input');
			input.type = 'date';
			input.setAttribute('aria-label', 'New value for ' + settingLabel(button).toLowerCase());
			const toInputValue = value => {
				const slash = /^(\d{4})\/(\d{1,2})\/(\d{1,2})$/.exec(value || '');
				if (slash) return `${slash[1]}-${slash[2].padStart(2, '0')}-${slash[3].padStart(2, '0')}`;
				return /^\d{4}-\d{2}-\d{2}$/.test(value || '') ? value : '';
			};
			const draft = readDraft(button);
			input.value = toInputValue(draft !== undefined ? draft : button.dataset.value);
			input.addEventListener('input', () => { if (input.value) writeDraft(button, input.value.replace(/-/g, '/')); });
			readValue = () => input.value ? input.value.replace(/-/g, '/') : '';
			editor.append(input, save, cancel);
			focusControl = input;
		}
		button.replaceWith(editor);
		editor._originButton = button;
		focusControl.focus();
		if (focusControl.select) focusControl.select();
		cancel.addEventListener('click', () => {
			clearDraft(button);
			editor.replaceWith(button);
			output.textContent = '';
			button.focus();
		}, {once:true});
		save.addEventListener('click', async () => {
			const value = readValue();
			if (!value) {
				output.textContent = 'Choose a date.';
				focusControl.focus();
				return;
			}
			for (const control of editor.querySelectorAll('button')) control.disabled = true;
			taskRunning = true;
			setActionButtons();
			output.textContent = 'Saving...';
			try {
				const result = await runAction('schedule', `${generation}|${identity}|${setting}|${value}`, () => {});
				if (!result.updated) throw new Error(result.message || 'KeyBind rejected the setting change.');
				button.dataset.value = result.setting_value;
				clearDraft(button);
				button.textContent = result.setting_value === '' ? '(empty)' : result.setting_value;
				output.textContent = 'Saved';
				setTimeout(() => { if (output.textContent === 'Saved') output.textContent = ''; }, 3000);
			} catch (error) {
				output.textContent = stopped || disconnected
					? 'Connection lost. The setting may have changed. Refresh to verify; the request has not been repeated.' : error.message;
			} finally {
				taskRunning = false;
				editor.replaceWith(button);
				setActionButtons();
				if (!stopped && !disconnected) refresh().catch(() => {});
			}
		}, {once:true});
	}
	async function unlinkSentinel(event) {
		const button = event.currentTarget;
		if (taskRunning || stopped || disconnected) return;
		const card = button.closest('.sentinel-card');
		const name = card.querySelector('h2').textContent;
		if (!window.confirm(`Unlink "${name}" so it keeps its own individual Task?`)) return;
		taskRunning = true;
		setActionButtons();
		try {
			const result = await runAction('link', `${button.dataset.generation}|${button.dataset.control}`, () => {});
			if (!result.updated) throw new Error(result.message || 'KeyBind rejected the unlink request.');
			reloadAfterChange();
		} catch (error) {
			taskRunning = false;
			setActionButtons();
			const output = card.querySelector('.report-state-result');
			if (output) output.textContent = stopped || disconnected ? 'Connection lost. The Sentinel may have been unlinked. Refresh to verify; the request has not been repeated.' : error.message;
		}
	}
	function linkedGroupKey(other) {
		return other.dataset.linkKey || '';
	}
	async function linkSentinel(event) {
		const button = event.currentTarget;
		if (taskRunning || stopped || disconnected) return;
		const card = button.closest('.sentinel-card');
		if (!card) return;
		const ownName = card.querySelector('h2').textContent;
		const unlinked = [];
		const groups = new Map();
		for (const c of document.querySelectorAll('.sentinel-card')) {
			if (c === card || c.dataset.kind !== 'File') continue;
			const name = c.querySelector('h2').textContent;
			if (c.querySelector('.report-edit[data-link="unlink"]')) {
				const key = linkedGroupKey(c) || name;
				if (!groups.has(key)) groups.set(key, []);
				if (!groups.get(key).includes(name)) groups.get(key).push(name);
			} else unlinked.push(name);
		}
		const hasAny = unlinked.length + groups.size > 0;
		const backdrop = document.createElement('div');
		backdrop.className = 'report-hotkey-backdrop upper';
		const dialog = document.createElement('div');
		dialog.className = 'report-hotkey-dialog';
		dialog.setAttribute('role', 'dialog');
		dialog.setAttribute('aria-modal', 'true');
		const heading = document.createElement('h2');
		heading.textContent = 'Link Sentinel';
		dialog.append(heading);
		const intro = document.createElement('p');
		if (hasAny) intro.textContent = 'Share one Task with the selected Sentinels or groups.';
		else intro.textContent = 'No other file Sentinels to link with.';
		dialog.append(intro);
		function linkChoice(label, value) {
			const lab = document.createElement('label');
			lab.style.display = 'block';
			const box = document.createElement('input');
			box.type = 'checkbox';
			box.value = value;
			lab.append(box, document.createTextNode(' ' + label));
			return lab;
		}
		const list = document.createElement('div');
		list.style.maxHeight = '16rem';
		list.style.overflow = 'auto';
		if (unlinked.length) {
			const caption = document.createElement('div');
			caption.style.fontWeight = 'bold';
			caption.textContent = 'Unlinked file Sentinels';
			list.append(caption);
			for (const name of unlinked) list.append(linkChoice(name, name));
		}
		for (const members of groups.values()) {
			const caption = document.createElement('div');
			caption.style.fontWeight = 'bold';
			caption.textContent = 'Linked group:';
			list.append(caption);
			list.append(linkChoice(members.join(', '), members[0]));
		}
		dialog.append(list);
		const buttons = document.createElement('div');
		buttons.className = 'report-hotkey-buttons';
		const cancel = document.createElement('button');
		cancel.type = 'button';
		cancel.textContent = 'Cancel';
		const link = document.createElement('button');
		link.type = 'button';
		link.textContent = 'Link';
		link.disabled = true;
		buttons.append(cancel, link);
		dialog.append(buttons);
		backdrop.append(dialog);
		document.body.append(backdrop);
		const close = () => { backdrop.remove(); button.focus(); };
		cancel.addEventListener('click', close, {once:true});
		backdrop.addEventListener('click', event => { if (event.target === backdrop) close(); });
		backdrop.addEventListener('keydown', event => { if (event.key === 'Escape') close(); });
		list.addEventListener('change', () => { link.disabled = ![...list.querySelectorAll('input:checked')].length; });
		link.addEventListener('click', async () => {
			const names = [...list.querySelectorAll('input:checked')].map(box => box.value);
			if (!names.length) { close(); return; }
			link.disabled = cancel.disabled = true;
			taskRunning = true;
			setActionButtons();
			try {
				const identity = button.dataset.control;
				const generation = button.dataset.generation;
				for (const name of names) {
					const result = await runAction('link', `${generation}|${identity}|${name}`, () => {});
					if (!result.updated) throw new Error(result.message || 'KeyBind rejected the link request.');
				}
				backdrop.remove();
				reloadAfterChange();
			} catch (error) {
				taskRunning = false;
				setActionButtons();
				backdrop.remove();
				const output = card.querySelector('.report-state-result');
				if (output) output.textContent = stopped || disconnected ? 'Connection lost. The link may have changed. Refresh to verify; the request has not been repeated.' : error.message;
				button.focus();
			}
		}, {once:true});
		if (hasAny) { const first = list.querySelector('input'); if (first) first.focus(); } else cancel.focus();
	}
	// Refresh after a pushed definition change only when report editing is idle.
	// Reads pending state, shared action flags and visible editors. Returns no
	// value; clears pending work before the existing preserving reload path.
	function flushReportUpdate() {
		if (!reportUpdatePending || taskRunning || optionTaskBusy || document.hidden) return;
		if (!toolbar.hidden || document.querySelector('.report-rename-input,.report-setting-edit,.report-grace-input,.report-hotkey-backdrop:not([hidden]),dialog[open]')) return;
		reportUpdatePending = false;
		reloadAfterChange();
	}
	// Receive status and change notifications through one persistent connection.
	// Reads the protected API base and report revision; emits Options updates
	// through a document event. Reconnection is EventSource's responsibility.
	// Returns no value; never submits Tasks or periodically fetches reports.
	function connectEvents() {
		if (!livePage || (liveEvents && liveEvents.readyState !== EventSource.CLOSED)) return;
		if (!base) {
			// Static demo pages have no server; drive the page through the
			// bundled demo responder instead, like send() does. The event
			// goes out on a timer so the options page has finished loading
			// and its update listener is registered. Otherwise every
			// control stays disabled forever on the demo pages.
			if (window.KeyBindDemo && window.KeyBindDemo.request) {
				refresh().then(data => setTimeout(() => document.dispatchEvent(
					new CustomEvent('keybind-server-update', {detail: {...data, reset: true}}))), 0).catch(() => {});
				return;
			}
			unavailable();return;
		}
		const events = new EventSource(new URL('events', base));
		liveEvents = events;
		const receive = event => {
			let data;
			try {data = JSON.parse(event.data);} catch {unavailable();return;}
			disconnected = false;stopped = false;
			display(data);
			document.dispatchEvent(new CustomEvent('keybind-server-update', {detail:{...data, reset:event.type === 'ready' || data.reset === true}}));
			const report = document.querySelector('[data-report-revision]');
			const kind = location.pathname.match(/\/(HotKeys|Triggers|Sentinels|Schedules)\.html$/i)?.[1];
			if (report && kind) {
				const revision = `${data.generation}:${data.revision}`;
				if ((event.type === 'ready' && report.dataset.reportRevision !== revision) || data.reports?.some(name => name.toLowerCase() === kind.toLowerCase())) {
					reportUpdatePending = true;
				}
			}
			setActionButtons();
		};
		events.addEventListener('ready', receive);
		events.addEventListener('changed', receive);
		events.addEventListener('status', receive);
		events.onerror = () => unavailable(events.readyState === EventSource.CLOSED);

	}
	window.addEventListener('pagehide', () => {if (liveEvents) liveEvents.close();liveEvents = null;});
	window.addEventListener('pageshow', event => {if (event.persisted) connectEvents();});
	document.addEventListener('visibilitychange', flushReportUpdate);
	for (const type of ['click','focusout']) document.addEventListener(type, () => queueMicrotask(flushReportUpdate));
	function reloadAfterChange() {
		const search = document.querySelector('#search');
		const scope = document.querySelector('#scope');
		const kind = document.querySelector('#kind');
		const state = document.querySelector('#state');
		const filters = {};
		for (const control of [search, scope, kind, state]) if (control) filters[control.id] = control.value;
		const open = [...document.querySelectorAll('.sentinel-card')].filter(card => { const details = card.querySelector('details'); return details && details.open; }).map(card => JSON.stringify([card.dataset.kind, card.dataset.scope, card.querySelector('h2').textContent]));
		history.replaceState({...history.state, keybindReport: {filters, open, scroll: window.scrollY}}, '');
		location.reload();
	}
	for (const button of document.querySelectorAll('.report-setting-text')) {
		button.addEventListener('click', () => editTextSetting(button));
	}
	document.addEventListener('click', event => {
		for (const editor of document.querySelectorAll('.report-setting-edit')) {
			if (editor.contains(event.target)) continue;
			const origin = editor._originButton;
			if (!origin || event.target === origin) continue;
			const card = editor.closest('.sentinel-card');
			if (card && card.contains(event.target)) continue;
			const openInput = editor.querySelector('input');
			if (openInput) writeDraft(origin, openInput.value);
			const out = editor.parentElement.querySelector('.report-setting-result');
			editor.replaceWith(origin);
			if (out) out.textContent = '';
		}
	});
	for (const button of document.querySelectorAll('.report-edit[data-link="unlink"]')) {
		button.addEventListener('click', unlinkSentinel);
	}
	for (const button of document.querySelectorAll('.report-edit[data-link="link"]')) {
		button.addEventListener('click', linkSentinel);
	}
	for (const button of settingButtons) {
		button.title = button.dataset.setting === 'grace' ? 'Click to edit the grace period; leaving the input saves it.' : `${settingLabel(button)}. Click to change Yes/No and save.`;
		button.addEventListener('click', () => button.dataset.setting === 'grace'
			? editGrace(button) : saveSetting(button, button.dataset.value === '1' ? '0' : '1'));
	}

	// One toolbar and history popup move between focused Task inputs. Command
	// examples and history come from the same AutoIt functions as the Task Editor.
	document.addEventListener('keydown', event => {
		if (event.altKey && !event.ctrlKey && !event.metaKey && !event.shiftKey && event.key.toLowerCase() === 't') {
			event.preventDefault();
			if (!stopped && !disconnected && !taskRunning && lastTaskForm && !lastTaskForm.closest('[hidden]') && lastTaskForm.querySelector('.server-task-run')) lastTaskForm.requestSubmit();
		}
	});

	// Idle reports check at expiry or on tab activation. A failed connection
	// retries every five seconds while visible. An acknowledged Task retries
	// its own result reads; neither path resubmits a Task or renews expiry.
	if (!livePage) {
		setInterval(() => {
			if (!stopped && !document.hidden && !taskRunning && (disconnected
				? Date.now() >= retryAt : expires !== null && Date.now() >= expires)) {
				expires = null;
				refresh().catch(() => {});
			}
		}, 1000);
		document.addEventListener('visibilitychange', () => {
			if (!document.hidden && !stopped) refresh().catch(() => {});
		});
	}
	const serverOff = (document.querySelector('main.sentinel-report') || {dataset: {}}).dataset.server === '0';
	if (serverOff) {
		stopped = true;
		disconnected = true;
		const playground = document.querySelector('#server-playground');
		if (playground) {
			playground.replaceChildren();
			const notice = document.createElement('p');
			notice.style.fontFamily = 'Consolas,"Courier New",monospace';
			notice.style.fontSize = '.8rem';
			notice.append("KeyBind's server was disabled when this report was generated. Live controls are unavailable. Enable in Options > Server then run ");
			const noticeCommand = document.createElement('code');
			noticeCommand.textContent = command;
			noticeCommand.tabIndex = 0;
			noticeCommand.title = 'Click to select this command.';
			noticeCommand.addEventListener('click', () => getSelection().selectAllChildren(noticeCommand));
			noticeCommand.addEventListener('keydown', event => { if (event.key === 'Enter' || event.key === ' ') { event.preventDefault(); getSelection().selectAllChildren(noticeCommand); } });
			notice.append(noticeCommand, ' to regenerate this report.');
			playground.append(notice);
		}
		setActionButtons();
	} else {
		if (livePage) connectEvents();else refresh().catch(() => {});
	}
	return api;
})();


// Options controls use the shared transport and action queue.
// Web group order is saved in server_group_order; desktop order is separate.
(() => {
'use strict';
if (!document.querySelector('.general-options')) return;
const cards = [...document.querySelectorAll('#cards .sentinel-card')];
// Group IDs index the saved rem offsets; dragging never changes this order.
// The page embeds saved offsets and explicit baseline widths from bundled CSS.
const cardWidthHolder = document.querySelector('#cards');
const cardWidthDefaults = cardWidthHolder.dataset.groupBaseWidths.split('|');
const cardWidthBaselines = Array(cards.length).fill(0);
const cardWidthValues = Array(12).fill(0);
let cardWidthDirty = false, cardWidthTimer = null, cardWidthDrag = null;

// Options alone gets the page cog. The shared report code never creates it.
// Status supplies the ini percentage; saves reuse savePlain() and its Task
// result checks. No browser storage is used for this preference.
const PAGE_SCALE_DEFAULT = 100, PAGE_SCALE_STEP = 5;
let pageScaleValue = null, pageScaleSaving = false;
const pageScale = document.createElement('div');pageScale.id = 'options-page-scale';
pageScale.innerHTML = '<button type="button" class="page-scale-toggle" aria-label="Adjust Options page scale" aria-expanded="false" aria-controls="options-page-scale-panel"><span aria-hidden="true">&#9881;</span></button>' +
	'<div id="options-page-scale-panel" class="page-scale-panel" role="group" aria-label="Options page scale" hidden>' +
	'<button type="button" data-page-scale="-1" aria-label="Decrease Options page scale by 5%" disabled>-</button>' +
	'<button type="button" data-page-scale="1" aria-label="Increase Options page scale by 5%" disabled>+</button>' +
	'<button type="button" data-page-scale="reset" title="Reset Options page scale to 100%" disabled>Reset</button></div>' +
	'<output class="page-scale-result" role="status" aria-live="polite" hidden></output>';
document.body.append(pageScale);
const pageScaleToggle = pageScale.querySelector('.page-scale-toggle');
const pageScalePanel = pageScale.querySelector('.page-scale-panel');
const pageScaleResult = pageScale.querySelector('.page-scale-result');
const pageScaleButtons = [...pageScalePanel.querySelectorAll('button')];
const pageScaleMinus = pageScalePanel.querySelector('[data-page-scale="-1"]');
const pageScalePlus = pageScalePanel.querySelector('[data-page-scale="1"]');
// Keep pill visibility and the cog's accessibility state consistent.
// Takes the desired open Boolean; reads pageScalePanel/pageScaleToggle and
// updates hidden/aria-expanded. Returns no value and writes no preferences.
// Hover, keyboard focus, touch clicks and dismissal events call this.
function setPageScaleOpen(open) {
	pageScalePanel.hidden = !open;
	pageScaleToggle.setAttribute('aria-expanded', String(open));
}
pageScale.addEventListener('mouseenter', () => setPageScaleOpen(true));
pageScale.addEventListener('mouseleave', () => {if (!pageScale.contains(document.activeElement)) setPageScaleOpen(false);});
pageScale.addEventListener('focusin', () => setPageScaleOpen(true));
pageScale.addEventListener('focusout', event => {if (!pageScale.contains(event.relatedTarget) && !pageScale.matches(':hover')) setPageScaleOpen(false);});
pageScaleToggle.addEventListener('click', () => setPageScaleOpen(true));
document.addEventListener('click', event => {
	if (!pageScale.contains(event.target)) setPageScaleOpen(false);
});
pageScale.addEventListener('keydown', event => {
	if (event.key === 'Escape') {pageScaleToggle.focus();setPageScaleOpen(false);}
});
for (const button of pageScaleButtons) button.addEventListener('click', () => changePageScale(button.dataset.pageScale));
// Apply a saved percentage to Options through the root CSS variable.
// Takes a positive multiple of five and writes the CSS scale, cog title and -/+ titles.
// The browser scales all relative lengths. Invalid values return false;
// valid values return true. Status reads and +/-/reset call this; no ini write.
function applyPageScale(value) {
	if (!Number.isSafeInteger(value) || value < PAGE_SCALE_STEP || value % PAGE_SCALE_STEP !== 0) return false;
	if (value === pageScaleValue) return true;
	pageScaleValue = value;
	document.documentElement.style.setProperty('--page-scale', `${value}%`);
	pageScaleToggle.title = `Options page scale: ${value}%`;
	pageScaleMinus.title = `Decrease Options page scale by 5% (current ${value}%)`;
	pageScalePlus.title = `Increase Options page scale by 5% (current ${value}%)`;
	pageScalePanel.setAttribute('aria-label', `Options page scale: ${value}%`);
	return true;
}
// Save one five-point step or a reset through the existing Options Task queue.
// Reads the confirmed percentage and connection state. Applies the preview,
// saves server_page_scale, and restores the previous scale on failure. The
// promise resolves without a value; an error appears beside the page cog.
// Status updates cannot replace the preview while the save is pending.
async function changePageScale(action) {
	if (pageScaleSaving || pageScaleValue === null || blockedReason()) return;
	const previous = pageScaleValue;
	const value = action === 'reset' ? PAGE_SCALE_DEFAULT : previous + Number(action)*PAGE_SCALE_STEP;
	if (value === previous || value < PAGE_SCALE_STEP || !Number.isSafeInteger(value)) return;
	pageScaleSaving = true;taskRunning = true;setInputs();
	pageScaleResult.hidden = true;pageScaleResult.textContent = '';
	applyPageScale(value);
	try {await savePlain('server_page_scale', String(value));}
	catch (error) {
		applyPageScale(previous);
		pageScaleResult.textContent = `Could not save Options page scale. ${error.message}`;
		pageScaleResult.hidden = false;
	} finally {pageScaleSaving = false;taskRunning = false;setInputs();}
}

// Read the original natural width with its CSS tweak after controls load.
// Takes one card; reads its bundled default width and the root font size.
// Temporarily removes custom bounds and hides the slider row, measures the
// default in rem and sets three-section spacing to 1rem at that width.
// Gaps scale with spare width and reach zero before captions clip. Reads
// caption and control widths; weights columns by their combined widths,
// writes row and section CSS properties, then restores the card state. Returns the measured card width.
function measureCardWidthBaseline(card) {
	const index = Number(card.dataset.group)-1;
	const original = card.style.cssText;
	const panel = card.querySelector('.card-width-panel');
	const hidden = panel?.hidden;
	if (panel) panel.hidden = true;
	card.style.width = cardWidthDefaults[index];
	card.style.minWidth = '0';card.style.maxWidth = '100%';
	const rem = parseFloat(getComputedStyle(document.documentElement).fontSize);
	const width = card.getBoundingClientRect().width/rem;
	for (const row of card.querySelectorAll('.option-row-three')) {
		const sectionWidths = [...row.children].map(section => {
			const caption = section.querySelector('.option-row-caption');
			const control = section.querySelector('.option-row-control');
			const sectionWidth = caption.scrollWidth+control.getBoundingClientRect().width;
			section.style.setProperty('--option-row-section-width', `${sectionWidth/rem}rem`);
			return sectionWidth;
		});
		const contentWidth = sectionWidths.reduce((total, sectionWidth) => total+sectionWidth, 0);
		row.style.setProperty('--option-row-columns', sectionWidths.map(sectionWidth => `minmax(0,${sectionWidth}fr)`).join(' '));
		// Share spare width between three label/control spaces and two gaps.
		const spareWidth = Math.max((2*row.children.length-1)*rem, row.getBoundingClientRect().width-contentWidth);
		row.style.setProperty('--option-row-content-width', `${contentWidth/rem}rem`);
		row.style.setProperty('--option-row-gap-scale', rem/spareWidth);
	}
	card.style.cssText = original;
	if (panel) panel.hidden = hidden;
	cardWidthBaselines[index] = width;
	return width;
}
function applyCardWidth(card, value) {
	const index = Number(card.dataset.group)-1;
	const baseline = cardWidthBaselines[index] || measureCardWidthBaseline(card);
	const limit = Math.floor(baseline*5)/10;
	card.dataset.widthOffset = value;
	value = Math.max(-limit, Math.min(limit, value));
	cardWidthValues[index] = value;
	card.style.width = value === 0 ? cardWidthDefaults[index] : `${baseline+value}rem`;
	card.style.minWidth = `min(100%, ${baseline/2}rem)`;
	card.style.maxWidth = `min(100%, ${baseline*1.5}rem)`;
	const slider = card.querySelector('.card-width-slider');
	if (slider) {slider.min = -limit;slider.max = limit;slider.value = value;slider.setAttribute('aria-valuetext', `${value}rem`);slider.title = `${value}rem`;}
}
// Keep every card at its current position while a pointer changes width.
// Takes the active card; snapshots card rectangles and inline widths, plus
// the holder height. Fixed positions prevent flex wrapping from moving the
// slider under the pointer. The starting pointer, value and slider width
// provide a stable drag scale while the card changes width. Reads
// cardWidthValues; writes cardWidthDrag.
function beginCardWidthDrag(card, event) {
	if (cardWidthDrag) return;
	const holder = cardWidthHolder.getBoundingClientRect();
	const entries = cards.map(item => {
		const style = getComputedStyle(item);
		return {card:item, rect:item.getBoundingClientRect(), width:item.style.width, marginLeft:parseFloat(style.marginLeft), marginTop:parseFloat(style.marginTop)};
	});
	const slider = card.querySelector('.card-width-slider');
	cardWidthDrag = {card, entries, height:cardWidthHolder.style.height, slider, pointerX:event.clientX, moved:false, sliderLeft:slider.getBoundingClientRect().left, sliderWidth:slider.getBoundingClientRect().width, value:Number(slider.value), minimum:Number(slider.min), maximum:Number(slider.max)};
	cardWidthHolder.style.height = `${holder.height}px`;
	for (const entry of entries) {
		entry.card.style.position = 'absolute';
		entry.card.style.left = `${entry.rect.left-holder.left-cardWidthHolder.clientLeft+cardWidthHolder.scrollLeft-entry.marginLeft}px`;
		entry.card.style.top = `${entry.rect.top-holder.top-cardWidthHolder.clientTop+cardWidthHolder.scrollTop-entry.marginTop}px`;
		entry.card.style.width = `${entry.rect.width}px`;
	}
}
// Restore ordinary flex wrapping after release, cancellation or focus loss.
// Reads the saved geometry and final offsets; clears cardWidthDrag, removes
// temporary positions and restores widths. Returns without changes if idle.
function endCardWidthDrag(event) {
	if (!cardWidthDrag) return;
	const drag = cardWidthDrag;cardWidthDrag = null;
	if (!drag.moved && event?.type === 'pointerup') {
		drag.slider.value = drag.minimum+(event.clientX-drag.sliderLeft)*(drag.maximum-drag.minimum)/drag.sliderWidth;
		drag.slider.dispatchEvent(new Event('input', {bubbles:true}));
	}
	cardWidthHolder.style.height = drag.height;
	for (const entry of drag.entries) {
		for (const property of ['position', 'left', 'top']) entry.card.style.removeProperty(property);
		entry.card.style.width = entry.width;
	}
	applyCardWidth(drag.card, cardWidthValues[Number(drag.card.dataset.group)-1]);
	if (Number(drag.slider.value) !== drag.value) drag.slider.dispatchEvent(new Event('change', {bubbles:true}));
}
window.addEventListener('blur', endCardWidthDrag);
function applyCardWidths(raw) {
	const values = String(raw || '').split(',');
	if (values.length !== cardWidthValues.length || values.some(value => !/^-?(?:\d+(?:\.\d+)?|\.\d+)$/.test(value.trim()) || !Number.isFinite(Number(value)))) return false;
	for (const card of cards) applyCardWidth(card, Number(values[Number(card.dataset.group) - 1]));
	return true;
}
// Save through the existing setting action after the slider is released.
// Busy actions defer this save; failures retain the live width for retry.
async function saveCardWidths(card) {
	clearTimeout(cardWidthTimer);
	if (taskRunning || KeyBindServer.busy()) {cardWidthTimer = setTimeout(() => saveCardWidths(card), 150);return;}
	const blocked = blockedReason();
	if (blocked) {groupMessage(card, blocked, '', {temporary:true});return;}
	const value = cardWidthValues.join(',');
	taskRunning = true;setInputs();
	try {
		await savePlain('server_group_widths', value);
		if (cardWidthValues.join(',') === value) cardWidthDirty = false;
		groupMessage(card, 'Width saved', '', {temporary:true});
		clearTimeout(card.cardWidthValueTimer);
		card.cardWidthValueTimer = setTimeout(() => {
			const output = card.querySelector('.group-result');
			if (!card.querySelector('.card-width-panel').hidden && output && !output.querySelector('.group-status')) showCardWidthValue(card);
		}, OPTIONS_MESSAGE_MS + 50);
	} catch (error) {groupMessage(card, error.message, '', {temporary:true});}
	finally {taskRunning = false;setInputs();}
}
function showCardWidthValue(card) {
	const value = cardWidthValues[Number(card.dataset.group)-1];
	groupMessage(card, `${value > 0 ? '+' : ''}${value}rem`);
}
function clearCardWidthValue(card) {
	const output = card.querySelector('.group-result');
	const status = output && output.querySelector('.group-status');
	if (status && (/^[+-]?(?:\d+(?:\.\d+)?|\.\d+)rem$/.test(status.textContent) || status.textContent === 'Width saved')) groupMessage(card);
}
for (const card of cards) {
	const toggle = document.createElement('button');
	toggle.type = 'button';toggle.className = 'card-width-toggle';toggle.innerHTML = '<span aria-hidden="true">&#9881;</span>';
	toggle.setAttribute('aria-label', `Adjust ${card.getAttribute('aria-label')} card width`);toggle.setAttribute('aria-expanded', 'false');
	const panel = document.createElement('div');panel.className = 'card-width-panel';panel.hidden = true;panel.id = `card-width-${card.dataset.group}`;
	toggle.setAttribute('aria-controls', panel.id);
	const slider = document.createElement('input');slider.type = 'range';slider.className = 'card-width-slider';slider.step = '0.1';slider.value = '0';
	slider.setAttribute('aria-label', `${card.getAttribute('aria-label')} card width adjustment in rem`);
	const reset = document.createElement('button');reset.type = 'button';reset.className = 'option-action card-width-reset';reset.textContent = 'Reset';
	reset.setAttribute('aria-label', `Reset ${card.getAttribute('aria-label')} card width`);
	const widthControls = document.createElement('div');widthControls.className = 'card-width-controls';
	panel.append(slider, reset);widthControls.append(toggle, panel);card.append(widthControls);
	toggle.addEventListener('click', () => {
		panel.hidden = !panel.hidden;toggle.setAttribute('aria-expanded', String(!panel.hidden));
	if (!panel.hidden) showCardWidthValue(card);
	else {clearTimeout(card.cardWidthValueTimer);clearCardWidthValue(card);}
	});
	slider.addEventListener('pointerdown', event => {
		if (event.button !== 0 || slider.disabled) return;
		event.preventDefault();slider.focus({preventScroll:true});
		beginCardWidthDrag(card, event);slider.setPointerCapture(event.pointerId);
	});
	slider.addEventListener('pointermove', event => {
		const drag = cardWidthDrag;
		if (!drag || drag.slider !== slider || !slider.hasPointerCapture(event.pointerId)) return;
		event.preventDefault();
		if (event.clientX !== drag.pointerX) drag.moved = true;
		const value = drag.value+(event.clientX-drag.pointerX)*(drag.maximum-drag.minimum)/drag.sliderWidth;
		slider.value = Math.max(drag.minimum, Math.min(drag.maximum, value));
		slider.dispatchEvent(new Event('input', {bubbles:true}));
	});
	for (const type of ['pointerup', 'pointercancel', 'lostpointercapture']) slider.addEventListener(type, endCardWidthDrag);
	slider.addEventListener('input', () => {
		cardWidthDirty = true;applyCardWidth(card, Number(slider.value));
		showCardWidthValue(card);
	});
	slider.addEventListener('change', () => saveCardWidths(card));
	reset.addEventListener('click', () => {
		if (slider.disabled || reset.disabled) return;
		if (cardWidthValues[Number(card.dataset.group)-1] === 0) {showCardWidthValue(card);return;}
		cardWidthDirty = true;applyCardWidth(card, 0);
		showCardWidthValue(card);saveCardWidths(card);
	});
}
if (!applyCardWidths(cardWidthHolder.dataset.groupWidths)) applyCardWidths(cardWidthValues.join(','));
// Match Work pips' visible caption gap to Final 5s pips without moving the
// left caption or either checkbox. Observes the left pair after layout; reads
// its first caption and checkbox bounds, then writes the gap used by CSS.
// The row's inline-size containment prevents this spacing changing its width.
const hiitPips = document.querySelector('.hiit-pips');
if (hiitPips) new ResizeObserver(() => {
	const caption = hiitPips.querySelector('label > span');
	const text = document.createRange();text.selectNodeContents(caption);
	const right = Math.min(text.getBoundingClientRect().right, caption.getBoundingClientRect().right);
	const gap = hiitPips.querySelector('input').getBoundingClientRect().left-right;
	hiitPips.style.setProperty('--hiit-pip-gap', `${gap}px`);
	const control = hiitPips.closest('.sentinel-card').querySelector('[data-key="hiit_default_work_time"]');
	hiitPips.style.setProperty('--hiit-pip-control-width', `${control.getBoundingClientRect().width}px`);
}).observe(hiitPips.querySelector('label'));
const state = document.querySelector('#server-state');
const controls = [...document.querySelectorAll('[data-key]')];
const logLevelKeys = new Map([['debug_log', 'debug_level'], ['server_log', 'server_debug_level']]);
const logLevelInputs = controls.filter(input => [...logLevelKeys.values()].includes(input.dataset.key));
const scriptUrl = document.currentScript.src;
const base = location.protocol === 'http:' && location.hostname === '127.0.0.1'
	? new URL('./api/', scriptUrl) : null;
let taskRunning = false;
let stopped = false;
let disconnected = true;
let refreshing = null;
let generation = null;
let optionsLoaded = false;
// Outages during shared Task polling also require a full Options reload.
document.addEventListener('keybind-server-offline', () => { optionsLoaded = false; });
let pendingOrder = false;
let mailPasswordEditable = false;
let mailFieldsEditable = false;
let installedFonts = [];
let fontSampleText = '';
const RETRY_MS = 5000;
const OPTIONS_MESSAGE_MS = 3000;

function setInputs() {
	const disabled = disconnected || stopped || taskRunning || KeyBindServer.busy();
	for (const slider of document.querySelectorAll('.card-width-slider')) slider.disabled = disabled;
	for (const button of pageScaleButtons) button.disabled = disabled || pageScaleValue === null || (button.dataset.pageScale === '-1' && pageScaleValue <= PAGE_SCALE_STEP);
	const hooks = controls.find(input => input.dataset.key === 'low_level_hooks');
	const alwaysOn = controls.find(input => input.dataset.key === 'server_always_on')?.checked;
	let blockedMailNotice = '';
	for (const input of controls) {
		const password = input.dataset.key === 'mail_pass';
		const mailBlocked = input.dataset.kind === 'secret' && (password ? !mailPasswordEditable : input.dataset.encrypted !== 'false' && !mailFieldsEditable);
		input.disabled = disabled || mailBlocked || ((input.dataset.key === 'use_raw_hooks' || input.dataset.key === 'notify_on_hooks') && hooks && !hooks.checked)
			|| (input.dataset.kind === 'font' && input.dataset.field === '0' && !installedFonts.length)
			|| (input.dataset.key === 'server_keep_alive' && alwaysOn);
		input.hidden = mailBlocked;
		if (mailBlocked) {
			input.value = '';
			if (password || !blockedMailNotice) blockedMailNotice = password ? 'Full security required' : 'Origin checking required';
		}
		if (password) {
			input.placeholder = mailPasswordEditable ? 'Type a new password' : 'Enable token and Origin protection to change password';
			if (!mailPasswordEditable) input.value = '';
		}
	}
	const mailGroup = document.querySelector('[data-group="9"]');
	const mailStatus = mailGroup.querySelector('.group-result');
	if (blockedMailNotice && (!mailStatus.textContent || mailStatus.dataset.messageTag === 'security') && !mailStatus.classList.contains('is-saving')) {
		groupMessage(mailGroup, blockedMailNotice, '', {tag: 'security'});
	} else if (!blockedMailNotice && mailStatus.dataset.messageTag === 'security') groupMessage(mailGroup);
	const openOverlayOutput = document.querySelector('.report-hotkey-backdrop:not([hidden]) .server-task-result');
	if (openOverlayOutput) {
		if (disconnected || stopped) {
			if (!openOverlayOutput.textContent && !openOverlayOutput.dataset.offlineNote) {
				openOverlayOutput.textContent = 'KeyBind is unavailable here. Reconnect, then run the Task again';
				openOverlayOutput.dataset.offlineNote = '1';
			}
		} else if (openOverlayOutput.dataset.offlineNote) {
			delete openOverlayOutput.dataset.offlineNote;
			if (openOverlayOutput.textContent === 'KeyBind is unavailable here. Reconnect, then run the Task again') openOverlayOutput.textContent = '';
		}
	}
	const skipRow = document.querySelector('#record-skip-row');
	if (skipRow) skipRow.hidden = !mailPasswordEditable;
	const test = document.querySelector('#mail-test');
	if (test) test.disabled = disabled;
	const defineFetch = document.querySelector('#define-fetch');
	if (defineFetch) defineFetch.disabled = disabled;
	for (const remove of document.querySelectorAll('.app-remove')) remove.disabled = disabled;
	const refreshControl = document.querySelector('#refresh');
	if (refreshControl) refreshControl.disabled = taskRunning || KeyBindServer.busy();
	for (const button of document.querySelectorAll('.option-action')) button.disabled = disabled;
	for (const [pathKey, levelKey] of logLevelKeys) {
		const path = controls.find(input => input.dataset.key === pathKey);
		const level = logLevelInputs.find(input => input.dataset.key === levelKey);
		const logDisabled = disabled || !(Number(level.value) > 0);
		const row = path.closest('dl > div');
		row.querySelector('dt').setAttribute('aria-disabled', String(logDisabled));
		for (const control of row.querySelectorAll('input,button')) control.disabled = logDisabled;
	}
	datePresets.disabled = disconnected || stopped || datePresets.options.length < 2
		|| (taskRunning && dateFormat.closest('.sentinel-card').querySelector('.group-result').dataset.messageTag !== 'date_format');
	const soundMaster = controls.find(input => input.dataset.key === 'keybind_sounds');
	for (const row of document.querySelectorAll('.notification-beep-row')) {
		const masterOff = !row.querySelector('[data-key]').dataset.key.startsWith('hiit_') && !soundMaster?.checked;
		const soundDisabled = disabled || masterOff;
		row.classList.toggle('sound-disabled', masterOff);
		for (const control of row.querySelectorAll('input,button')) control.disabled = soundDisabled;
	}
	setBeepAvailability();
	KeyBindServer.optionBusy(disabled);
	syncTitles();
}
// Give each associated label the control's tooltip. The first setting
// control in a definition-list row also supplies the row caption's tip.
function labelTitle(input) {
	if (!input.title) return;
	for (const label of input.labels || []) label.title = input.title;
	const row = input.closest('dl > div');
	if (!row || row.querySelector('[data-key]') !== input) return;
	const label = row.querySelector('dt');
	if (label) label.title = input.title;
	// Companion actions without their own tip use the KeyBind setting tip.
	for (const button of row.querySelectorAll('button.option-action:not([title]), button[data-option-tip]')) {
		button.dataset.optionTip = '';
		button.title = input.title;
	}
}
// Show the picker sample text in the group status area in the row's
// current font, size, weight and style. Only shows over an empty or
// sample status so real feedback is never covered.
function showFontSample(input) {
	const card = input.closest('.sentinel-card');
	const output = card?.querySelector('.group-result');
	if (!output || (output.dataset.messageTag && output.dataset.messageTag !== 'font_sample')) return;
	const fields = fontFields(input);
	const name = fields.length ? fields[0].value.trim() : '';
	if (!name) return;
	groupMessage(input, fontSampleText || 'AaBbCc 0123456789', '', {tag: 'font_sample'});
	const status = output.querySelector('.group-status');
	if (!status) return;
	const size = Number(fields[1] ? fields[1].value : NaN);
	const parts = controlValue(input).split('|');
	const weight = Number(parts[2]);
	const style = Number(parts[3]);
	status.style.fontFamily = `"${name}", sans-serif`;
	if (size >= 6 && size <= 72) status.style.fontSize = `${size}pt`;
	if (weight >= 100 && weight <= 900) status.style.fontWeight = String(weight);
	status.style.fontStyle = style === 2 ? 'italic' : 'normal';
	status.style.textDecoration = style === 4 ? 'underline' : 'none';
}
// Clear a sample preview. Leaves any other status text alone.
function hideFontSample(input) {
	const card = input.closest('.sentinel-card');
	const output = card?.querySelector('.group-result');
	if (output && output.dataset.messageTag === 'font_sample') groupMessage(input);
}
// The offline note lives on each control, next to its server tip, the
// same way report pages annotate unavailable controls.
function syncTitles() {
	const note = 'KeyBind server is currently unavailable.';
	for (const input of controls) {
		if (input.dataset.kind === 'hotkey') {
			const current = input.dataset.hotkey ? friendlyHotKey(input.dataset.hotkey) : 'disabled';
			const tip = (input.dataset.tip || 'Choose the recorder hotkey.') + '\nCurrent hotkey: ' + current;
			input.title = (disconnected || stopped) ? `${tip}\n${note}` : tip;
			labelTitle(input);
			continue;
		}
		if (input.dataset.tip) input.title = (disconnected || stopped) ? `${input.dataset.tip}\n${note}` : input.dataset.tip;
		labelTitle(input);
	}
}
function blockedReason() {
	if (stopped) return !base ? 'Open this page with Options() to connect.' : 'Access was revoked or this page has an invalid token. Run Options() for a new connection.';
	if (disconnected) return 'KeyBind server unavailable. Reconnecting...';
	if (taskRunning || KeyBindServer.busy()) return 'Wait for the pending action to finish.';
	return null;
}
function display(data) {
	if (!pageScaleSaving) applyPageScale(data.server_page_scale);
	mailPasswordEditable = data.mail_password_editable === true;
	mailFieldsEditable = data.mail_fields_editable === true;
	const restarted = generation !== null && data.generation !== generation;
	generation = data.generation;
	if (restarted) optionsLoaded = false;
	if (state.dataset.connectionMessage || restarted) {
		const message = restarted ? ' KeyBind server reconnected.' : ' Reconnected to KeyBind.';
		state.textContent = message;
		delete state.dataset.connectionMessage;
		clearTimeout(state.clearTimer);
		state.clearTimer = setTimeout(() => { if (state.textContent === message) state.textContent = ''; }, RETRY_MS);
	}
	setInputs();
}
function unavailable(expired = false) {
	disconnected = true;
	stopped = expired || !base;
	state.textContent = !base ? ' Open this page with Options() to connect.'
		: stopped ? ' Access was revoked or this page has an invalid token. Run Options() for a new connection.'
		: ' KeyBind server unavailable. Reconnecting...';
	state.dataset.connectionMessage = 'true';
	setInputs();
}
async function send(action, body, method) {
	try {
		const data = await KeyBindServer.request(action, body, method);
		if (disconnected) { disconnected = false; setInputs(); }
		return data;
	} catch (error) {
		const connection = KeyBindServer.connection();
		if (connection.disconnected || connection.stopped) unavailable(connection.stopped);
		throw error;
	}
}
// One shared status check; reads never renew the listener timeout.
function refresh() {
	if (!refreshing) refreshing = send('status?changes=1', '', 'GET').then(data => {
		display(data);
		return (optionsLoaded ? applyChanges(data.changes) : loadOptions()).then(() => data);
	}).catch(error => {
		const connection = KeyBindServer.connection();
		if (connection.disconnected || connection.stopped) unavailable(connection.stopped);
		else { state.textContent = ` ${error.message}`; state.dataset.connectionMessage = 'true'; }
		throw error;
	}).finally(() => {
		refreshing = null;
	});
	return refreshing;
}
async function runAction(body, progress) {
	try { return await KeyBindServer.runAction('task', body, progress); }
	catch (error) {
		const connection = KeyBindServer.connection();
		if (connection.disconnected || connection.stopped) unavailable(connection.stopped);
		throw error;
	}
}
function draftKey(input) {
	return 'keybind-option|' + input.dataset.key;
}
// Checkboxes save on click and display confirmed values, not saved drafts.
function readDraft(input) {
	if (input.dataset.kind === 'secret' || input.dataset.kind === 'check') return undefined;
	try { const v = localStorage.getItem(draftKey(input)); return v === null ? undefined : v; }
	catch (error) { return undefined; }
}
function writeDraft(input, value) {
	if (input.dataset.kind === 'secret' || input.dataset.kind === 'check') return;
	try { localStorage.setItem(draftKey(input), value); } catch (error) {}
}
function clearDraft(input) {
	try { localStorage.removeItem(draftKey(input)); } catch (error) {}
}
function controlValue(input) {
	if (input.dataset.kind === 'font') return fontFields(input).map(field => field.type === 'checkbox'
		? (field.dataset.field === '2' ? (field.checked ? '700' : '400') : (field.checked ? '2' : '0')) : field.value.trim()).join('|');
	if (input.type === 'checkbox') return input.checked ? 'on' : 'off';
	return input.value;
}
function fontFields(input) {
	const fields = [...input.closest('dd').querySelectorAll('[data-kind="font"]')];
	fields.sort((a, b) => Number(a.dataset.field) - Number(b.dataset.field));
	return fields;
}
function validateFont(value) {
	const parts = String(value).split('|');
	while (parts.length < 4) parts.push('');
	if (!installedFonts.some(name => name.toLowerCase() === parts[0].toLowerCase())) return 'Select an installed font.';
	if (!/^\d+(?:\.\d+)?$/.test(parts[1]) || Number(parts[1]) < 6 || Number(parts[1]) > 72) return 'Enter a size from 6 to 72 points.';
	if (!/^\d+$/.test(parts[2]) || Number(parts[2]) < 100 || Number(parts[2]) > 900) return 'Enter an integer weight from 100 to 900.';
	if (!/^\d+$/.test(parts[3]) || Number(parts[3]) > 14 || (Number(parts[3]) & 14) !== Number(parts[3])) return 'Choose Normal, Italic or Underline.';
	return '';
}
function applyValue(input, value) {
	if (logLevelInputs.includes(input) && String(value) === '0') value = 'off';
	if (input.type === 'checkbox' && input.dataset.kind !== 'font') {
		input.checked = ['on', 'true', '1'].includes(String(value).toLowerCase());
	} else if (input.type === 'color') {
		const text = String(value).trim();
		const rgb = /^#?[0-9a-f]{6}$/i.test(text) ? parseInt(text.replace(/^#/, ''), 16) : Number(text);
		if (Number.isInteger(rgb) && rgb >= 0 && rgb <= 0xffffff) input.value = `#${rgb.toString(16).padStart(6, '0')}`;
	} else if (input.tagName === 'SELECT' && input.dataset.kind !== 'font') {
		const match = [...input.options].some(option => option.value === value || option.text === value);
		if (match) input.value = value;
	} else if (input.dataset.kind === 'font') {
		const parts = String(value).split('|');
		for (const field of fontFields(input)) {
			const index = Number(field.dataset.field);
			if (index >= parts.length) continue;
			if (field.type === 'checkbox') field.checked = index === 2 ? Number(parts[index]) >= 500 : (Number(parts[index]) & 2) !== 0;
			else field.value = index === 0 ? installedFonts.find(name => name.toLowerCase() === parts[0].toLowerCase()) || '' : parts[index];
		}
	} else {
		input.value = value;
	}
}
// Split a status message into title and sub-title on its first line
// break or sentence stop, so every status reads the same without
// touching each call. Dots inside runs (..., .exe) never split.
function splitStatus(text) {
	const line = text.indexOf('\n');
	let stop = text.indexOf('. ');
	while (stop >= 0 && (text[stop - 1] === '.' || text[stop + 2] === '.')) stop = text.indexOf('. ', stop + 1);
	if (line >= 0 && (stop < 0 || line < stop)) return [text.slice(0, line).trim(), text.slice(line + 1).trim()];
	if (stop >= 0) return [text.slice(0, stop).trim(), text.slice(stop + 2).trim()];
	return [text, ''];
}
// Routes Options feedback to the posting control's group heading.
// Reads source's nearest .sentinel-card and its .group-result. Returns that
// output, or null when absent. Replaces text, spinner, tag and earlier timer.
// Paths summaries shorten visible feedback; title retains the full message.
// subStatus appears beneath the main text in square brackets.
// Temporary messages clear after three seconds; other messages stay until
// replaced. Tags identify security and load notices during later refreshes.
function groupMessage(source, message = '', subStatus = '', {busy = false, temporary = false, tag = '', summary = ''} = {}) {
	const card = source.closest('.report-hotkey-backdrop, .sentinel-card');
	const output = card?.querySelector('.group-result');
	if (!output) return null;
	clearTimeout(output.clearTimer);
	// Pare every message the same way: first line or sentence becomes the
	// title, the rest becomes the sub-title, trailing stops go, and
	// overlong titles wrap words into the sub-title.
	const split = splitStatus(message);
	message = split[0];
	if (split[1]) subStatus = split[1] + (subStatus ? ' ' + subStatus : '');
	if (message.length > 48) {
		const space = message.lastIndexOf(' ', 48);
		if (space > 0) {
			subStatus = message.slice(space + 1).trim() + (subStatus ? ' ' + subStatus : '');
			message = message.slice(0, space).trim();
		}
	}
	if (message.endsWith('.') && !message.endsWith('...')) message = message.slice(0, -1);
	if (subStatus.endsWith('.') && !subStatus.endsWith('...')) subStatus = subStatus.slice(0, -1);
	output.replaceChildren();
	if (message || subStatus || busy) {
		const main = document.createElement('span');
		main.className = 'group-status';
		main.textContent = card.dataset.group === '4' && summary ? summary : message;
		output.append(main);
		if (subStatus) {
			const sub = document.createElement('small');
			sub.className = 'group-substatus';
			sub.textContent = '[' + subStatus + ']';
			output.append(sub);
		}
	}
	output.title = message + (subStatus ? '\n[' + subStatus + ']' : '');
	output.dataset.messageTag = tag;
	output.classList.toggle('is-saving', busy);
	if (busy) output.setAttribute('aria-label', output.title || 'Working');
	else output.removeAttribute('aria-label');
	if (temporary) output.clearTimer = setTimeout(() => groupMessage(card), OPTIONS_MESSAGE_MS);
	return output;
}
document.addEventListener('option-message', event => groupMessage(event.target, event.detail));
async function savePlain(key, value) {
	if (/^hiit_default_speech_(get_ready|work|rest)$/.test(key)) {
		await send('speech-save', key + '|' + value);
		return;
	}
	const result = await runAction(`KeyBind(${key}|${value})`);
	if (result.state !== 'returned') throw new Error(result.message || 'KeyBind did not run this change.');
	if (String(result.value).toLowerCase() === 'false') throw new Error(result.message || 'KeyBind rejected the change; check its value.');
}
function pageToken() {
	const parts = new URL('./', scriptUrl).pathname.split('/').filter(Boolean);
	return parts.length ? parts[parts.length - 1] : '';
}
async function sha256hex(text) {
	const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
	return [...new Uint8Array(digest)].map(b => b.toString(16).padStart(2, '0')).join('');
}
// Wire encryption mirrors ServerMailWireDecrypt(): SHA-256 CTR over the
// UTF-8 bytes, keyed token plus nonce plus salt plus 8-hex counter.
async function wireEncrypt(plain, key, salt) {
	if (!crypto.subtle) throw new Error('This browser cannot encrypt; use the desktop Config Editor.');
	const bytes = new TextEncoder().encode(plain);
	if (bytes.length > 1024) throw new Error('The mail setting exceeds the 1024-byte wire limit.');
	const cache = {};
	let hex = '';
	for (let p = 0; p < bytes.length; p++) {
		const block = Math.floor(p / 32);
		if (!(block in cache)) cache[block] = await sha256hex(key + salt + block.toString(16).padStart(8, '0'));
		hex += (bytes[p] ^ parseInt(cache[block].substr((p % 32) * 2, 2), 16)).toString(16).padStart(2, '0');
	}
	return hex;
}
async function saveSecret(input, value) {
	const token = pageToken();
	if (input.dataset.key !== 'mail_pass' && input.dataset.encrypted === 'false') {
		const result = await send('mail', `plain|${input.dataset.key}|${value}`, 'POST');
		input.dataset.encrypted = String(result.encrypted === true);
		return;
	}
	if (!mailFieldsEditable || (input.dataset.key === 'mail_pass' && !mailPasswordEditable)) throw new Error('Required server protection is disabled.');
	async function once() {
		const challenge = await send('mail-challenge', '', 'GET');
		const hex = await wireEncrypt(value, token + challenge.nonce, challenge.salt);
		return send('mail', `${challenge.nonce}|${input.dataset.key}|${hex}`, 'POST');
	}
	try {
		const result = await once();
		input.dataset.encrypted = String(result.encrypted === true);
	} catch (error) {
		if (/fresh challenge/i.test(error.message)) {
			const result = await once();
			input.dataset.encrypted = String(result.encrypted === true);
		} else throw error;
	}
}
// Mirror the desktop Config Editor SSL toggle: unchecking SSL moves the
// mail port to 25, checking restores 465 unless the live port already
// names another server. Empty, non-numeric or 25 becomes 465; any other
// number is kept. Updates the port input at once and saves the paired
// value after the SSL save confirms, so a failed SSL save leaves the
// port untouched.
async function syncMailPort(checked) {
	const port = document.querySelector('[data-key="mail_port"]');
	if (!port) return;
	const current = port.value.trim();
	const desired = checked ? (/^\d+$/.test(current) && Number(current) !== 25 ? String(Number(current)) : '465') : '25';
	if (current === desired) { clearDraft(port); return; }
	port.value = desired;
	writeDraft(port, desired);
	await savePlain('mail_port', desired);
	clearDraft(port);
}
async function saveControl(event) {
	const input = event.currentTarget;
	if (input.disabled) return;
	groupMessage(input);
	const blocked = blockedReason();
	if (blocked) { groupMessage(input, blocked, '', {summary: stopped || disconnected ? 'Offline' : 'Busy'}); return; }
	if (input.dataset.key === 'server_enabled' && !input.checked && !window.confirm('Disabling the server will DISABLE this web page!\nReally disable KeyBind server?')) { input.checked = true; setInputs(); return; }
	if (input.dataset.kind === 'secret' && (input.dataset.key === 'mail_pass' ? !mailPasswordEditable : input.dataset.encrypted !== 'false' && !mailFieldsEditable)) {
		setInputs();
		return;
	}
	const value = controlValue(input);
	if (input.dataset.kind === 'number' && value !== '') {
		if ((input.min !== '' && Number(value) < Number(input.min)) || (input.max !== '' && Number(value) > Number(input.max))) {
			groupMessage(input, input.max === '' ? `Enter at least ${input.min}.` : `Enter ${input.min} to ${input.max}.`);
			return;
		}
	}
	if (input.dataset.kind === 'font') {
		const complaint = validateFont(value);
		if (complaint) { groupMessage(input, complaint); return; }
	}
	writeDraft(input, value);
	groupMessage(input, 'Saving...', '', {busy: true, tag: input.dataset.key});
	taskRunning = true;
	setInputs();
	try {
		if (input.dataset.kind === 'beep' && !(await send('beep', value)).valid) throw new Error('Invalid Beep parameters. Use the Beep editor to check the values.');
		if (input.dataset.key === 'mail_pass' && !mailPasswordEditable) throw new Error('Enable token protection and Origin checking to change the mail password.');
		if (input.dataset.kind === 'secret') await saveSecret(input, value);
		else await savePlain(input.dataset.key, value);
		if (input.dataset.key === 'mail_ssl') await syncMailPort(input.checked);
		clearDraft(input);
		if (input.dataset.kind === 'task' || input.dataset.kind === 'speech') input.defaultValue = value;
		if (input.dataset.key === 'mail_pass') input.value = '';
		groupMessage(input, 'Saved', '', {temporary: true});
		return true;
	} catch (error) {
		groupMessage(input, (stopped || disconnected) && /lost|expired|offline/i.test(error.message)
			? 'Connection lost. Refresh to verify; the change was not repeated.' : error.message, '', {summary: stopped || disconnected ? 'Offline' : 'Save failed'});
	} finally {
		taskRunning = false;
		setInputs();
		if (pendingOrder) { pendingOrder = false; saveOrder(); }
		else if (!disconnected && !stopped) refresh().catch(() => {});
	}
}
async function loadOptions() {
	try {
		const data = await send('options?keys=option_group_order,server_group_order,server_group_widths', '', 'GET');
		const byKey = new Map();
		for (const option of data.options || []) byKey.set(`${option.section}|${option.key}`.toLowerCase(), option);
		const widths = byKey.get('keybind|server_group_widths');
		if (widths && !cardWidthDirty) applyCardWidths(widths.value);
		const order = byKey.get('keybind|server_group_order') || byKey.get('keybind|option_group_order');
		if (order && order.value) applyOrder(order.value.split(',').map(part => part.trim()).filter(part => part !== ''));
	} catch (error) {
		state.textContent = `Could not load option order: ${error.message}. Refresh to retry.`;
	}
	for (const card of cards) delete card.dataset.loaded;
	watchGroups();
	optionsLoaded = true;
	setInputs();
}
let groupObserver = null;
function watchGroups() {
	if (groupObserver) groupObserver.disconnect();
	groupObserver = new IntersectionObserver(entries => {
		for (const entry of entries) {
			if (entry.isIntersecting) { groupObserver.unobserve(entry.target); loadGroup(entry.target); }
		}
	}, {rootMargin: '200px'});
	for (const card of cards) groupObserver.observe(card);
}
// Use the same value/protection rules for initial group data and live updates.
function applyOption(found, fields) {
	if (String(found.key).toLowerCase() === 'record_skip_passwords' && !mailPasswordEditable) return;
	for (const input of fields.filter(field => String(field.dataset.key).toLowerCase() === String(found.key).toLowerCase())) {
		if (input.dataset.kind === 'hotkey') {
			const draft = readDraft(input);
			applyHotKeyValue(input, draft !== undefined ? draft : found.value, found.tip);
			continue;
		}
		if (found.tip && input.dataset.kind !== 'font') { input.title = found.tip; input.dataset.tip = found.tip; }
		labelTitle(input);
		input.dataset.encrypted = String(found.encrypted === true || found.protected === true);
		if (input.dataset.key === 'mail_pass' || found.protected) {
			input.value = '';
			if (input.dataset.key !== 'mail_pass') input.placeholder = mailFieldsEditable ? 'Value unavailable' : 'Enable Origin checking';
			continue;
		}
		input.removeAttribute('placeholder');
		if (input.dataset.kind === 'task') input.defaultValue = found.value;
		// Task rows show the last confirmed value only. Unsaved overlay
		// text stays in the overlay draft and never lands in the card.
		const draft = input.dataset.kind === 'task' ? undefined : readDraft(input);
		applyValue(input, draft !== undefined ? draft : found.value);
	}
}
// Apply delivered changes to loaded groups and both debug-level controls.
// Log rows depend on these levels even before their groups load. Other lazy
// groups read on demand; existing unsaved browser drafts remain in effect.
async function applyChanges(changes) {
	if (!changes) return;
	const fields = controls.filter(input => input.closest('.sentinel-card').dataset.loaded === 'true' || logLevelInputs.includes(input));
	for (const option of changes.options || []) {
		applyOption(option, fields);
		if (option.key === 'server_group_order' && option.value) applyOrder(option.value.split(',').map(value => value.trim()).filter(Boolean));
		if (option.key === 'server_group_widths' && !cardWidthDirty) applyCardWidths(option.value);
	}
	const list = document.querySelector('#app-list');
	if (list && (!appsOverlay.hidden || (changes.apps && list.closest('.sentinel-card').dataset.loaded === 'true'))) {
		await loadApps(changes.apps ? changes : null);
	}
	setInputs();
}
async function loadGroup(card) {
	if (card.dataset.loaded) return;
	const output = card.querySelector('.group-result');
	let fields = [...card.querySelectorAll('[data-key]')];
	if (card.dataset.group === '4') fields.push(...logLevelInputs);
	let keys = [...new Set(fields.filter(input => input.dataset.key !== 'record_skip_passwords' || mailPasswordEditable).map(input => String(input.dataset.key).toLowerCase()))];
	if (!keys.length) {
		card.dataset.loaded = 'true';
		setInputs();
		return;
	}
	let query = 'options?keys=' + keys.join(',');
	if (card.querySelector('[data-kind="font"]')) query += '&fonts=1';
	if (card.querySelector('[data-voices]')) query += '&voices=1';
	if (card.querySelector('[data-notification-beeps]')) query += '&sounds=1';
	try {
		const data = await send(query, '', 'GET');
		if (card.querySelector('[data-notification-beeps]')) {
			renderNotificationSounds(card, data.notification_sounds || []);
			fields = [...card.querySelectorAll('[data-key]')];
			keys = [...new Set(fields.map(input => input.dataset.key))];
			data.options = [...(data.options || []), ...(data.notification_sounds || [])];
			card.querySelector('[data-key="listview_notify_type"]')?.replaceChildren(...(data.alert_types || []).map(type => new Option(type, type)));
		}
		if (card.querySelector('[data-kind="font"]') && data.fonts) {
			installedFonts = data.fonts.filter(name => typeof name === 'string' && name !== '');
			if (typeof data.sample === 'string' && data.sample) fontSampleText = data.sample;
			for (const input of fields.filter(field => field.dataset.kind === 'font' && field.dataset.field === '0')) {
				const prompt = new Option(installedFonts.length ? 'Select a font' : 'Font list unavailable', '');
				prompt.disabled = true;
				input.replaceChildren(prompt, ...installedFonts.map(name => new Option(name, name)));
			}
		}
		for (const voice of fields.filter(field => field.hasAttribute('data-voices'))) {
			voice.replaceChildren(new Option('Default', ''), ...(data.voices || []).map(name => new Option(name, name)));
		}
		if (card.contains(datePresets)) datePresets.replaceChildren(new Option('Presets', ''), ...(data.date_presets || []).map(format => new Option(format, format)));
		const byKey = new Map();
		for (const option of data.options || []) byKey.set(`${option.section}|${option.key}`.toLowerCase(), option);
		const missing = [];
		for (const key of keys) {
			let found = null;
			for (const section of ['KeyBind', 'mail', 'sounds']) {
				const option = byKey.get(`${section}|${key}`.toLowerCase());
				if (option) { found = option; break; }
			}
			if (!found) { missing.push(key); continue; }
			applyOption(found, fields);
		}
		if (missing.length) {
			groupMessage(card, `No data for: ${missing.join(', ')}. Refresh to retry.`, '', {tag: 'load', summary: 'Unavailable'});
		} else {
			if (output?.dataset.messageTag === 'load') groupMessage(card);
			if (card.dataset.group === '11') loadApps().catch(() => {});
		}
		measureCardWidthBaseline(card);applyCardWidth(card, Number(card.dataset.widthOffset));
		card.dataset.loaded = 'true';
		setInputs();
	} catch (error) {
		groupMessage(card, `Could not load these options: ${error.message}. Refresh to retry.`, '', {tag: 'load', summary: 'Load failed'});
	}
}
function applyOrder(groups) {
	const holder = document.querySelector('#cards');
	const placed = new Set();
	for (const group of groups) {
		const card = cards.find(item => item.dataset.group === group);
		if (card && !placed.has(card)) { holder.append(card); placed.add(card); }
	}
	for (const card of cards) if (!placed.has(card)) holder.append(card);
}
function orderValue() {
	return [...document.querySelectorAll('#cards .sentinel-card')].map(card => card.dataset.group).join(',');
}
async function saveOrder() {
	if (taskRunning) { pendingOrder = true; return; }
	const blocked = blockedReason();
	if (blocked) { state.textContent = ` Order not saved: ${blocked}`; return; }
	taskRunning = true;
	setInputs();
	try {
		await savePlain('server_group_order', orderValue());
	} catch (error) {
		state.textContent = ` Order not saved: ${error.message}`;
	} finally {
		taskRunning = false;
		setInputs();
		if (pendingOrder) { pendingOrder = false; saveOrder(); }
		else if (!disconnected && !stopped) refresh().catch(() => {});
	}
}
function armDragging() {
	let dragged = null;
	for (const card of cards) {
		const handle = card.querySelector('h2');
		if (!handle) continue;
		handle.addEventListener('dragstart', () => { dragged = card; card.classList.add('dragging'); });
		handle.addEventListener('dragend', () => { card.classList.remove('dragging'); });
		card.addEventListener('dragover', event => { if (dragged && dragged !== card) event.preventDefault(); });
		card.addEventListener('drop', event => {
			event.preventDefault();
			if (!dragged || dragged === card) return;
			const holder = document.querySelector('#cards');
			const items = [...holder.querySelectorAll('.sentinel-card')];
			if (items.indexOf(dragged) < items.indexOf(card)) holder.insertBefore(dragged, card.nextSibling);
			else holder.insertBefore(dragged, card);
			saveOrder();
		});
	}
}
let appsSnapshot = null, appsRequest = 0;
async function loadApps(data = null) {
	const list = document.querySelector('#app-list');
	if (!list) return;
	const output = list.closest('.sentinel-card').querySelector('.group-result');
	const request = ++appsRequest;
	try {
		if (!data) data = await send('apps', '', 'GET');
		if (request !== appsRequest) return;
		const snapshot = JSON.stringify(data.apps || []);
		if (output?.dataset.messageTag === 'apps') groupMessage(list);
		if (snapshot === appsSnapshot) return;
		appsSnapshot = snapshot;
		list.replaceChildren();
		if (!data.apps || !data.apps.length) {
			const empty = document.createElement('div');
			empty.className = 'app-empty';
			empty.textContent = 'No apps currently have access.';
			list.append(empty);
		} else {
		for (const app of data.apps) {
			const row = document.createElement('div');
			row.className = 'authorised-app';
			const name = document.createElement('span');
			name.className = 'app-label';
			name.textContent = app.label;
			const kind = document.createElement('span');
			kind.className = 'app-kind';
			kind.textContent = `[${app.kind}]`;
			const remove = document.createElement('button');
			remove.type = 'button';
			remove.className = 'option-action app-remove';
			remove.dataset.appKey = app.key;
			remove.textContent = 'Remove';
			row.append(name, kind, remove);
			list.append(row);
		}
		}
	} catch (error) {
		if (request === appsRequest) groupMessage(list, (stopped || disconnected) ? 'Connection lost.' : error.message, '', {tag: 'apps'});
	} finally {
		setInputs();
	}
}
async function revokeApp(event) {
	const button = event.target.closest('.app-remove');
	if (!button) return;
	const card = button.closest('.sentinel-card');
	const row = button.closest('.authorised-app');
	groupMessage(card);
	const blocked = blockedReason();
	if (blocked) { groupMessage(card, blocked); return; }
	const label = row.querySelector('.app-label').textContent;
	let warning = `Revoke access for ${label}?`;
	if (button.dataset.appKey === 'keybind_server') warning += '\n\nRevoking KeyBind Server disconnects this page.';
	if (!window.confirm(warning)) return;
	taskRunning = true;
	setInputs();
	groupMessage(card, 'Revoking...', '', {busy: true});
	try {
		await send('revoke', button.dataset.appKey, 'POST');
		row.remove();
		const list = card.querySelector('#app-list');
		if (list && !list.querySelector('.authorised-app')) {
			const empty = document.createElement('div');
			empty.className = 'app-empty';
			empty.textContent = 'No apps currently have access.';
			list.append(empty);
		}
		groupMessage(card, 'Access revoked.', '', {temporary: true});
		closeAppsOverlay();
	} catch (error) {
		groupMessage(card, (stopped || disconnected) ? 'Connection lost. Refresh to verify; nothing else was repeated.' : error.message);
	} finally {
		taskRunning = false;
		setInputs();
		if (!disconnected && !stopped) refresh().catch(() => {});
	}
}
async function testMail(event) {
	const button = event.currentTarget;
	groupMessage(button);
	const blocked = blockedReason();
	if (blocked) { groupMessage(button, blocked); return; }
	taskRunning = true;
	setInputs();
	groupMessage(button, 'Sending test mail...', '', {busy: true});
	try {
		const result = await runAction('TestMailSettings()', (status) => {
			if (status === 'running') groupMessage(button, 'Waiting on the mail server...', '', {busy: true});
		});
		if (result.state !== 'returned' || result.type !== 'Bool') throw new Error(result.message || 'KeyBind did not run the mail test.');
		if (String(result.value).toLowerCase() !== 'true') throw new Error('Test mail failed. Check the Mail settings.');
		groupMessage(button, 'Test mail sent. Check your inbox.', '', {temporary: true});
	} catch (error) {
		groupMessage(button, (stopped || disconnected) ? 'Connection lost.' : error.message);
	} finally {
		taskRunning = false;
		setInputs();
		if (!disconnected && !stopped) refresh().catch(() => {});
	}
}
// Options HotKey editor. Recreates the HotKeys report "Edit your HotKey"
// dialog for data-kind="hotkey" buttons. Save posts KeyBind(key|value)
// through the report action queue; Disable saves a blank (disabled) hotkey.
// Drafts reuse the page options-draft key so unsaved choices survive reloads.
const hotKeyButtons = controls.filter(input => input.dataset.kind === 'hotkey');
let hotKeyButton = null;
const hotKeyTemplate = document.querySelector('#report-hotkey-activators');
const hotKeyOptions = hotKeyTemplate && hotKeyTemplate.content.querySelector('select');
let hotKeyBackdrop = null, hotKeyMods = [], hotKeyActivator = null, hotKeyError = null, hotKeyOk = null, hotKeyDisable = null, hotKeyTitle = null;
function friendlyHotKey(text) {
	const mods = (String(text).match(/^[\^!+#]*/) || [''])[0];
	let label = '';
	if (mods.includes('^')) label += 'Ctrl+';
	if (mods.includes('!')) label += 'Alt+';
	if (mods.includes('+')) label += 'Shift+';
	if (mods.includes('#')) label += 'Win+';
	return label + String(text).slice(mods.length);
}
function applyHotKeyValue(input, value, tip) {
	if (tip) input.dataset.tip = tip;
	input.dataset.hotkey = value;
}
function canonicalHotKey(text) {
	const mods = (text.match(/^[\^!+#]*/) || [''])[0];
	let ordered = '';
	for (const mod of ['^','!','+','#']) if (mods.includes(mod)) ordered += mod;
	return ordered + text.slice(mods.length);
}
function setHotKeyEditing(busy) {
	for (const button of hotKeyButtons) button.disabled = busy;
	hotKeyOk.disabled = busy || !hotKeyActivator.value;
	if (hotKeyDisable) hotKeyDisable.disabled = busy;
	for (const box of hotKeyMods) box.disabled = busy;
	hotKeyActivator.disabled = busy;
}
function hotKeyDraftText() {
	let mods = '';
	for (const mod of ['^','!','+','#']) if (hotKeyMods.some(box => box.checked && box.dataset.mod === mod)) mods += mod;
	return mods + hotKeyActivator.value;
}
function openHotKeyDialog(event) {
	if (hotKeyButton) return;
	if (!hotKeyBackdrop) { groupMessage(event.currentTarget, 'Refresh to load the HotKey editor.'); return; }
	const blocked = blockedReason();
	if (blocked) { groupMessage(event.currentTarget, blocked); return; }
	hotKeyButton = event.currentTarget;
	const draft = readDraft(hotKeyButton);
	const raw = draft !== undefined ? draft : (hotKeyButton.dataset.hotkey || '');
	const mods = (raw.match(/^[\^!+#]*/) || [''])[0];
	for (const box of hotKeyMods) box.checked = mods.includes(box.dataset.mod);
	const activator = raw.slice(mods.length);
	let matched = false;
	for (const option of hotKeyActivator.options) if (option.value === activator) { matched = true; break; }
	if (!matched && activator) {
		const custom = document.createElement('option');
		custom.value = activator;
		custom.textContent = activator;
		hotKeyActivator.appendChild(custom);
	}
	hotKeyActivator.value = activator;
	hotKeyTitle.textContent = 'Edit ' + (hotKeyButton.getAttribute('aria-label') || hotKeyButton.dataset.key);
	hotKeyError.textContent = '';
	hotKeyOk.disabled = !hotKeyActivator.value;
	hotKeyBackdrop.hidden = false;
	hotKeyActivator.focus();
}
function closeHotKeyDialog() {
	if (!hotKeyButton) return;
	hotKeyBackdrop.hidden = true;
	hotKeyError.textContent = '';
	hotKeyButton.focus();
	hotKeyButton = null;
}
async function saveHotKeyButton(value) {
	if (!hotKeyButton || (hotKeyOk.disabled && value !== '')) return;
	groupMessage(hotKeyButton);
	const blocked = blockedReason();
	if (blocked) { groupMessage(hotKeyButton, blocked); return; }
	setHotKeyEditing(true);
	groupMessage(hotKeyButton, 'Saving...', '', {busy: true});
	taskRunning = true;
	setInputs();
	try {
		await savePlain(hotKeyButton.dataset.key, value);
		clearDraft(hotKeyButton);
		applyHotKeyValue(hotKeyButton, value);
		groupMessage(hotKeyButton, 'Saved', '', {temporary: true});
		closeHotKeyDialog();
	} catch (error) {
		groupMessage(hotKeyButton, (stopped || disconnected) ? 'Connection lost. Refresh to verify; the change was not repeated.' : error.message);
	} finally {
		taskRunning = false;
		setHotKeyEditing(false);
		setInputs();
		if (!disconnected && !stopped) refresh().catch(() => {});
	}
}
if (hotKeyOptions && hotKeyButtons.length) {
	hotKeyBackdrop = document.createElement('div');
	hotKeyBackdrop.className = 'report-hotkey-backdrop upper';
	hotKeyBackdrop.hidden = true;
	hotKeyBackdrop.innerHTML = '<div class="report-hotkey-dialog" role="dialog" aria-modal="true" aria-labelledby="report-hotkey-title">' +
		'<h2 id="report-hotkey-title">Edit your HotKey</h2>' +
		'<div class="report-hotkey-mods">' +
		'<label><input type="checkbox" data-mod="^">Ctrl</label>' +
		'<label><input type="checkbox" data-mod="!">Alt</label>' +
		'<label><input type="checkbox" data-mod="+">Shift</label>' +
		'<label><input type="checkbox" data-mod="#">Win</label></div>' +
		'<label>Key <select class="report-hotkey-activator">' + hotKeyOptions.innerHTML + '</select></label>' +
		'<p class="report-hotkey-error" role="alert"></p>' +
		'<div class="report-hotkey-buttons"><button type="button" class="report-hotkey-disable">Disable</button>' +
		'<button type="button" class="report-hotkey-cancel">Cancel</button>' +
		'<button type="button" class="report-hotkey-ok">Save</button></div></div>';
	document.body.appendChild(hotKeyBackdrop);
	hotKeyMods = [...hotKeyBackdrop.querySelectorAll('[data-mod]')];
	hotKeyActivator = hotKeyBackdrop.querySelector('.report-hotkey-activator');
	hotKeyError = hotKeyBackdrop.querySelector('.report-hotkey-error');
	hotKeyOk = hotKeyBackdrop.querySelector('.report-hotkey-ok');
	hotKeyDisable = hotKeyBackdrop.querySelector('.report-hotkey-disable');
	hotKeyTitle = hotKeyBackdrop.querySelector('#report-hotkey-title');
	for (const box of hotKeyMods) box.addEventListener('change', () => { hotKeyOk.disabled = !hotKeyActivator.value; if (hotKeyButton) writeDraft(hotKeyButton, hotKeyDraftText()); });
	hotKeyActivator.addEventListener('change', () => { hotKeyOk.disabled = !hotKeyActivator.value; if (hotKeyButton) writeDraft(hotKeyButton, hotKeyDraftText()); });
	hotKeyBackdrop.querySelector('.report-hotkey-cancel').addEventListener('click', closeHotKeyDialog);
	hotKeyBackdrop.addEventListener('click', event => { if (event.target === hotKeyBackdrop) closeHotKeyDialog(); });
	hotKeyBackdrop.addEventListener('keydown', event => { if (event.key === 'Escape') closeHotKeyDialog(); });
	hotKeyOk.addEventListener('click', () => {
		const fresh = canonicalHotKey(hotKeyDraftText());
		if (canonicalHotKey(hotKeyButton.dataset.hotkey || '') === fresh) { closeHotKeyDialog(); return; }
		saveHotKeyButton(fresh);
	});
	hotKeyDisable.addEventListener('click', () => saveHotKeyButton(''));
}
const datePresets = document.querySelector('#date-presets');
const dateFormat = controls.find(input => input.dataset.key === 'date_format');
let dateFormatSave = null;
// Queue preset choices behind the format input's blur save. The dropdown
// stays enabled during that save so its first click is not swallowed.
datePresets.addEventListener('change', () => {
	const format = datePresets.value;
	datePresets.value = '';
	if (!format) return;
	dateFormatSave = Promise.resolve(dateFormatSave).then(() => {
		dateFormat.value = format;
		return saveControl({currentTarget: dateFormat});
	});
});
let defineUrlSave = null;
// Attach the existing save callback to an Options control. Static controls
// and live notification rows share this registration, including Task and
// font handling; only the definition URL and date format sequence saves.
function bindOptionControl(input) {
	if (input.dataset.kind === 'hotkey') input.addEventListener('click', openHotKeyDialog);
	else if (input.dataset.kind === 'task') input.addEventListener('option-task-save', saveControl);
	else if (input.dataset.key === 'speak_task_define_url') input.addEventListener('change', event => { defineUrlSave = saveControl(event); });
	else if (input === dateFormat) input.addEventListener('change', event => { dateFormatSave = saveControl(event); });
	else input.addEventListener('change', saveControl);
}
for (const input of controls) {
	bindOptionControl(input);
	labelTitle(input);
}
// Build notification rows from the live table; no beep keys or counts are
// embedded in the template. Replaces earlier rows on a full group refresh,
// registers their inputs with the existing save/draft/polling machinery,
// and leaves completion Tasks to the existing Task overlay.
function renderNotificationSounds(card, sounds) {
	for (const row of card.querySelectorAll('.notification-beep-row')) {
		const index = controls.indexOf(row.querySelector('[data-key]'));
		if (index >= 0) controls.splice(index, 1);
		row.remove();
	}
	const rows = card.querySelector('[data-notification-beeps]');
	for (const sound of sounds.filter(sound => (sound.beep || sound.speech) && sound.key.startsWith('hiit_') === (card.dataset.group === '12'))) {
		const row = document.createElement('div');
		row.className = 'notification-beep-row';
		const label = document.createElement('dt');
		label.textContent = sound.label.replace(/:$/, '');
		const value = document.createElement('dd');
		value.className = 'opt-val';
		const input = document.createElement('input');
		input.type = 'text';input.dataset.key = sound.key;input.dataset.kind = sound.speech ? 'speech' : 'beep';
		input.setAttribute('aria-label', sound.label);input.title = sound.tip;input.dataset.tip = sound.tip;
		const test = document.createElement('button');
		test.type = 'button';test.className = 'option-action';test.textContent = '\u25B6';
		test.title = 'Test ' + sound.label;test.setAttribute('aria-label', test.title);
		const edit = document.createElement('button');
		edit.type = 'button';edit.className = 'option-action';edit.textContent = sound.speech ? 'Speech' : 'Beep';
		edit.title = 'Edit ' + sound.label;
		for (const button of [test, edit]) button.addEventListener('mousedown', event => event.preventDefault());
		test.addEventListener('click', () => sound.speech ? previewSpeech(input, input.value) : previewNotificationBeep(input, input.value));
		edit.addEventListener('click', () => sound.speech ? openSpeechEditor(input, edit) : openBeepEditor(input, edit));
		value.append(input, test, edit);row.append(label, value);rows.append(row);
		controls.push(input);bindOptionControl(input);labelTitle(input);
	}
}

// Speech edits remain raw Speak arguments; previews and saves use dedicated
// routes, so text containing command-like punctuation cannot become a Task.
// Give parameter editors the same outside-click and Escape dismissal.
// Takes a backdrop element and its close callback; reads hidden to ignore
// closed editors. The callback decides whether closing is currently allowed.
function bindOverlayDismiss(backdrop, close) {
	backdrop.addEventListener('mousedown', event => {if (event.target === backdrop) close();});
	document.addEventListener('keydown', event => {
		if (event.key === 'Escape' && !backdrop.hidden) {event.preventDefault();close();}
	});
}

const speechEditor = document.querySelector('#speech-editor');
const speechRaw = document.querySelector('#speech-parameters');
const speechText = document.querySelector('#speech-text');
const speechVolume = document.querySelector('#speech-volume');
const speechRate = document.querySelector('#speech-rate');
const speechVoice = document.querySelector('#speech-voice');
const speechStatus = document.querySelector('#speech-status');
let speechRow = null, speechReturnTo = null;
function speechParts(raw) {
	if (/\r|\n|\x00/.test(raw)) return null;
	const parts = raw.split('|');
	if (parts.length > 5) return null;
	while (parts.length < 5) parts.push('-');
	return parts;
}
function speechFromRaw() {
	const parts = speechParts(speechRaw.value);
	for (const id of ['speech-save', 'speech-test']) document.querySelector('#' + id).disabled = !parts;
	if (!parts) { groupMessage(speechEditor, 'Enter Speak arguments: text|volume|rate|voice. HIIT speech never waits.', '', {temporary: true}); return; }
	speechText.value = parts[0].replaceAll('\\n', '\n');
	speechVolume.value = parts[1] === '-' ? '' : parts[1];
	speechRate.value = parts[2] === '-' ? '' : parts[2];
	speechVoice.value = parts[3] === '-' ? '' : parts[3];
	groupMessage(speechEditor);
}
function speechFromFields() {
	const parts = [speechText.value.replace(/\r\n|\r|\n/g, '\\n'), speechVolume.value || '-', speechRate.value || '-', speechVoice.value || '-'];
	while (parts.length > 1 && parts.at(-1) === '-') parts.pop();
	speechRaw.value = parts[0].trim() ? parts.join('|') : '';
	const valid = !!speechParts(speechRaw.value);
	for (const id of ['speech-save', 'speech-test']) document.querySelector('#' + id).disabled = !valid;
	groupMessage(speechEditor, valid ? '' : 'Use pipes only to separate Speak arguments.', '', {temporary: true});
}
async function openSpeechEditor(input, button) {
	if (blockedReason()) return;
	speechRow = input;speechReturnTo = button;speechRaw.value = input.value;
	document.querySelector('#speech-title').textContent = input.dataset.key.endsWith('_work') ? 'Work Speech' : 'Rest Speech';
	speechFromRaw();speechEditor.hidden = false;speechRaw.focus();
	try {
		const data = await send('options?keys=speech_default_voice&voices=1', '', 'GET');
		document.querySelector('#speech-voices').replaceChildren(...(data.voices || []).map(name => new Option(name, name)));
	} catch (error) { groupMessage(speechEditor, error.message, '', {temporary: true}); }
}
function closeSpeechEditor() {
	groupMessage(speechEditor);speechEditor.hidden = true;speechReturnTo?.focus();speechRow = null;
}
async function previewSpeech(input, parameters, output = null) {
	if (blockedReason()) return;
	try {
		const result = await KeyBindServer.runAction('speech-test', parameters, () => {});
		if (result.state !== 'returned' || result.error || String(result.value).toLowerCase() === 'false') throw new Error(result.message || 'Speech test failed.');
		if (output) groupMessage(output, 'Speech test started.', '', {temporary: true});
		else groupMessage(input, 'Speech test started.', '', {temporary: true});
	} catch (error) {
		if (output) groupMessage(output, error.message, '', {temporary: true});
		else groupMessage(input, error.message, '', {temporary: true});
	}
}
speechRaw.addEventListener('input', speechFromRaw);
for (const input of [speechText, speechVolume, speechRate, speechVoice]) input.addEventListener('input', speechFromFields);
document.querySelector('#speech-cancel').addEventListener('click', closeSpeechEditor);
bindOverlayDismiss(speechEditor, closeSpeechEditor);
document.querySelector('#speech-test').addEventListener('click', () => previewSpeech(speechRow, speechRaw.value, speechStatus));
document.querySelector('#speech-save').addEventListener('click', async () => {
	if (!speechRow || !speechParts(speechRaw.value)) return;
	const row = speechRow;row.value = speechRaw.value;
	await saveControl({currentTarget: row});
	if (row.defaultValue === row.value) closeSpeechEditor();
});

const beepBackdrop = document.querySelector('#beep-editor');
const beepText = document.querySelector('#beep-parameters');
const beepStatus = document.querySelector('#beep-status');
const beepSave = document.querySelector('#beep-save');
const beepTest = document.querySelector('#beep-test');
let beepRow = null, beepReturn = null, beepRevision = 0, beepTimer = null, beepValid = false, beepLoading = false;
const beepSpecs = [
	['freq', 'Frequency (Hz)', '500', 37, 32767],
	['dur', 'Duration (ms or s)', '1000', 10, 10000],
	['vol', 'Volume (%)', '100', 0, 100],
	['wave', 'Wave', 'sine'],
	['pan', 'Pan', '0', -100, 100],
	['adsr', 'ADSR', '5,0,100,5'],
	['phase', 'Phase (degrees)', '0', -360, 360],
	['duty', 'Duty (%)', '50', 0, 100]
];
for (const [key, caption, initial, min, max] of beepSpecs) {
	const block = document.createElement('fieldset');block.dataset.beepKey = key;
	const legend = document.createElement('legend');
	if (key === 'freq') legend.textContent = caption;
	else {
		const label = document.createElement('label'), toggle = document.createElement('input');
		toggle.type = 'checkbox';toggle.dataset.beepToggle = key;
		label.append(toggle, caption);legend.append(label);
	}
	block.append(legend);
	const values = key === 'adsr' ? initial.split(',') : [initial];
	for (const [index, value] of values.entries()) {
		const input = document.createElement(key === 'wave' ? 'select' : 'input');
		input.className = 'beep-value';input.setAttribute('aria-label', key === 'adsr' ? ['Attack (ms)', 'Decay (ms)', 'Sustain (%)', 'Release (ms)'][index] : caption);
		if (key === 'wave') input.replaceChildren(...['sine', 'triangle', 'square'].map(wave => new Option(wave, wave)));
		else {
			input.type = key === 'dur' ? 'text' : 'number';
			if (key !== 'dur') {input.min = key === 'adsr' ? 0 : min;input.max = key === 'adsr' ? (index === 2 ? 100 : 10000) : max;input.step = 'any';}
		}
		input.value = value;
		if (key === 'adsr') {
			const label = document.createElement('label');label.append(['Attack', 'Decay', 'Sustain', 'Release'][index], input);block.append(label);
		} else block.append(input);
	}
	beepBackdrop.querySelector('.beep-fields').append(block);
}

// Apply connection, request and optional-field states to the Beep overlay.
// Reads the active row, parsed validity and current field values; changes no
// preferences. setInputs() and Beep editing callbacks call this function.
function setBeepAvailability() {
	const busy = !!blockedReason(), locked = busy || beepLoading;
	beepText.disabled = busy;
	beepSave.disabled = locked || !beepValid;beepTest.disabled = locked || !beepValid;
	for (const block of beepBackdrop.querySelectorAll('[data-beep-key]')) {
		const toggle = block.querySelector('[data-beep-toggle]');
		if (toggle) toggle.disabled = locked;
		const wave = beepBackdrop.querySelector('[data-beep-key="wave"] select').value;
		for (const input of block.querySelectorAll('.beep-value')) {
			input.disabled = locked || (toggle && !toggle.checked) || (block.dataset.beepKey === 'duty' && wave === 'sine');
			if (block.dataset.beepKey === 'duty') {input.min = wave === 'square' ? 1 : 0;input.max = wave === 'square' ? 99 : 100;}
		}
	}
	beepBackdrop.querySelector('#beep-cancel').disabled = taskRunning || KeyBindServer.busy();
}

// Validate or edit raw parameters using the native Beep editor functions.
// An optional change supplies key, enabled and value. Only the latest reply
// for the open row updates controls; stale replies cannot replace newer text.
// Returns parsed data, or null for invalid syntax, stale replies or failure.
async function syncBeepEditor(change = null) {
	if (!beepRow || blockedReason()) return null;
	clearTimeout(beepTimer);
	const row = beepRow, revision = ++beepRevision, raw = beepText.value;
	beepLoading = true;beepValid = false;setBeepAvailability();
	try {
		const body = change ? `${change.key}|${change.enabled ? 1 : 0}|${change.value}|${raw}` : raw;
		const data = await send(change ? 'beep-parameter' : 'beep', body);
		if (row !== beepRow || revision !== beepRevision) return null;
		if (change || document.activeElement !== beepText) beepText.value = data.text;
		beepValid = data.valid === true;
		const slots = data.text.split('|'), values = new Map([['freq', slots[0]]]);
		for (const slot of slots.slice(1)) {
			const equals = slot.indexOf('=');
			values.set(equals < 0 ? 'dur' : slot.slice(0, equals).toLowerCase(), equals < 0 ? slot : slot.slice(equals + 1));
		}
		const effective = data.valid ? [data.note[0], data.note[1], data.note[2], data.note[3], data.note[4], data.note.slice(5, 9).join(','), data.note[9], data.note[10]] : null;
		for (const [index, [key, , initial]] of beepSpecs.entries()) {
			const block = beepBackdrop.querySelector(`[data-beep-key="${key}"]`), toggle = block.querySelector('[data-beep-toggle]');
			if (toggle) toggle.checked = values.has(key);
			const shown = values.has(key) ? (effective && key !== 'dur' ? effective[index] : values.get(key)) : initial;
			const parts = String(shown).split(',');
			for (const [part, input] of [...block.querySelectorAll('.beep-value')].entries()) input.value = parts[part] || '0';
		}
		beepStatus.textContent = data.valid ? `${data.note[0]} Hz, ${data.note[1]} ms, volume ${data.note[2]}%, ${data.note[3]}, pan ${data.note[4]}, ADSR ${data.note.slice(5, 9).join(',')}, phase ${data.note[9]}, duty ${data.note[10]}%` : 'Invalid Beep parameters. Check the values and their limits.';
		return data.valid ? data : null;
	} catch (error) {
		if (row === beepRow && revision === beepRevision) beepStatus.textContent = error.message;
		return null;
	} finally {
		if (row === beepRow && revision === beepRevision) {beepLoading = false;setBeepAvailability();}
	}
}

// Open the shared overlay for a notification input without saving it.
// Reads that input's current text; remembers the originating Beep button
// for focus restoration. Cancel discards overlay edits; Save uses saveControl.
function openBeepEditor(input, button) {
	if (blockedReason() || input.disabled) return;
	beepRow = input;beepReturn = button;beepText.value = input.value;
	beepBackdrop.querySelector('h2').textContent = 'Beep Editor: ' + input.getAttribute('aria-label');
	beepBackdrop.hidden = false;syncBeepEditor();beepText.focus();
}

// Close without writing the notification input or any preference.
// Invalidates pending replies, cancels delayed parsing and restores focus.
// Closing is refused while a queued Task or sound test is executing.
function closeBeepEditor() {
	if (taskRunning || KeyBindServer.busy()) return;
	clearTimeout(beepTimer);++beepRevision;beepBackdrop.hidden = true;beepRow = null;
	if (beepReturn && document.contains(beepReturn)) beepReturn.focus();
	beepReturn = null;
}

// Test parameters on the KeyBind PC through its acknowledged action queue.
// Reads the current volume there; writes no preference. Updates the supplied
// overlay status or the input's group status and restores controls on failure.
async function previewNotificationBeep(input, parameters, output = null) {
	if (blockedReason() || (input.disabled && !output)) return;
	taskRunning = true;setInputs();
	if (output) output.textContent = 'Playing Beep...';
	else groupMessage(input, 'Playing Beep...', '', {busy: true});
	try {
		const result = await KeyBindServer.runAction(input.dataset.key === 'hiit_default_pip' ? 'beep-test-pip' : 'beep-test', parameters, () => {});
		if (result.state !== 'returned' || result.error || String(result.value).toLowerCase() === 'false') throw new Error(result.message || 'Beep test failed.');
		if (output) output.textContent = input.dataset.key === 'hiit_default_pip' ? 'HIIT pip played.' : 'Beep played at the configured KeyBind volume.';
		else groupMessage(input, 'Beep played.', '', {temporary: true});
	} catch (error) {
		if (output) output.textContent = error.message;
		else groupMessage(input, error.message);
	} finally {
		taskRunning = false;setInputs();
	}
}

beepText.addEventListener('input', () => {
	clearTimeout(beepTimer);++beepRevision;beepValid = false;beepLoading = true;setBeepAvailability();
	beepTimer = setTimeout(() => syncBeepEditor(), 200);
});
beepBackdrop.querySelector('.beep-fields').addEventListener('change', event => {
	const block = event.target.closest('[data-beep-key]');
	if (!block) return;
	const toggle = block.querySelector('[data-beep-toggle]');
	const fields = [...block.querySelectorAll('.beep-value')];
	if ((!toggle || toggle.checked) && fields.some(input => !input.disabled && !input.checkValidity())) {beepValid = false;beepStatus.textContent = 'Check the field limits.';setBeepAvailability();return;}
	syncBeepEditor({key: block.dataset.beepKey, enabled: !toggle || toggle.checked, value: fields.map(input => input.value).join(',')});
});
beepBackdrop.querySelector('#beep-cancel').addEventListener('click', closeBeepEditor);
bindOverlayDismiss(beepBackdrop, closeBeepEditor);
beepSave.addEventListener('click', async () => {
	const parsed = await syncBeepEditor();
	if (!parsed || !beepRow) return;
	beepRow.value = parsed.text;
	if (await saveControl({currentTarget: beepRow})) closeBeepEditor();
});
beepTest.addEventListener('click', async () => {
	const parsed = await syncBeepEditor();
	if (parsed && beepRow) await previewNotificationBeep(beepRow, parsed.text, beepStatus);
});

// Fetch definition source through the acknowledged server queue. Source
// tokens retain original UTF-16 offsets without executing fetched HTML.
const defineDialog = document.querySelector('#define-sample-dialog');
const defineSource = document.querySelector('#define-source');
const defineUse = document.querySelector('#define-use');
let defineSample = null;
// Tokenize literal HTML without rendering it. All offsets remain UTF-16.
function defineLexSource(html) {
	const pattern = /<!--.*?(?:-->|$)|<(script|style)\b(?:"[^"]*"|'[^']*'|[^'">])*>.*?(?:<\/\1\s*>|$)|<(?:\/?[a-z][\w:.-]*|![a-z]+|\?)(?:"[^"]*"|'[^']*'|[^'">])*>|[^<]+|</gisy;
	return [...html.matchAll(pattern)].map(match => [match.index, match[0]]);
}
// Filter source for display while retaining each visible character's offset.
function defineViewTokens(html) {
	const tokens = defineLexSource(html);
	const body = tokens.findIndex(([, text]) => /^<body\b/i.test(text));
	const source = body < 0 ? tokens : tokens.slice(body + 1);
	const visible = [];
	let started = false, inHead = false;
	for (let [offset, text] of source) {
		if (/^<head\b/i.test(text)) { inHead = true; continue; }
		if (/^<\/head\b/i.test(text)) { inHead = false; continue; }
		if (inHead || /^(?:<!--|<(?:script|style)\b|<!|<\/?(?:html|body)\b)/is.test(text)) continue;
		const tag = text.startsWith('<') && text.length > 1;
		if (!started) {
			if (tag) continue;
			const leading = text.match(/^(?:\s|\u00a0|&nbsp;|&#0*160;|&#x0*a0;)*/i)[0].length;
			offset += leading; text = text.slice(leading);
			if (!text) continue;
			started = true;
		}
		if (!text.trim()) {
			const secondLine = text.indexOf('\n', text.indexOf('\n') + 1);
			if (secondLine >= 0) text = text.slice(0, secondLine + 1);
		}
		visible.push([offset, tag ? 'tag' : 'text', text]);
	}
	return visible;
}
// Mirror runtime DefineSpan() so browser markers capture the same text.
function defineCaptureSpan(html, marker, end = '') {
	if (!marker) return null;
	const lower = html.toLowerCase(), key = marker.toLowerCase();
	let anchor = lower.indexOf('id="' + key + '"');
	if (anchor < 0) anchor = lower.indexOf("id='" + key + "'");
	if (anchor < 0) anchor = lower.indexOf(key);
	if (anchor < 0) return null;
	let tagEnd = html.indexOf('>', anchor);
	if (tagEnd < 0) return null;
	let from = tagEnd + 1;
	const skipSpace = () => { while (/[ \t\r\n]/.test(html[from] || '') && from < html.length) from++; };
	skipSpace();
	while (html[from] === '<' && !html.startsWith('</', from)) {
		tagEnd = html.indexOf('>', from);
		if (tagEnd < 0) break;
		from = tagEnd + 1; skipSpace();
	}
	let scan = from, depth = 1, stop = -1;
	while (scan < html.length) {
		const at = html.indexOf('<', scan);
		if (at < 0) break;
		tagEnd = html.indexOf('>', at);
		if (tagEnd < 0) break;
		const tag = html.slice(at + 1, tagEnd).trim();
		if (tag.startsWith('/')) { if (--depth === 0) { stop = at; break; } }
		else if (tag && !/^[!?]/.test(tag) && !tag.endsWith('/') && !/^(?:area|base|br|col|embed|hr|img|input|link|meta|param|source|track|wbr)(?:\s|$)/i.test(tag)) depth++;
		scan = tagEnd + 1;
	}
	if (stop < 0) return null;
	const cut = end ? lower.slice(from, stop).indexOf(end.toLowerCase()) : -1;
	return [from, cut < 0 ? stop : from + cut];
}
// Choose markers locally; candidate priority and capture rules match the
// Config Editor's DeriveDefineMarkers(). No HTML is sent back to KeyBind.
function defineSelectionMarkers(html, from, to) {
	const selected = html.slice(from, to), left = selected.match(/^[\x09-\x0d ]*/)[0].length;
	from += left; to -= selected.match(/[\x09-\x0d ]*$/)[0].length;
	if (from >= to) throw new Error('Select the definition text first.');
	const before = html.slice(0, from), candidates = [], lower = html.toLowerCase();
	const count = text => lower.split(text.toLowerCase()).length - 1;
	for (const match of [...before.matchAll(/id="([^"\r\n]*)"/gi)].reverse()) {
		const value = match[1];
		if (value && (count('id="' + value + '"') === 1 || count("id='" + value + "'") === 1)) candidates.push(value);
	}
	for (const match of [...before.matchAll(/class="([^"\r\n]*)"/gi)].reverse()) {
		const value = match[1].trim().split(' ')[0];
		if (value) candidates.push(value);
	}
	const tagAt = html.lastIndexOf('<', from - 1), tagEnd = html.indexOf('>', tagAt);
	if (tagAt >= 0 && tagEnd >= 0 && tagEnd - tagAt < 120) candidates.push(html.slice(tagAt, tagEnd + 1).replace(/[\r\n]/g, ''));
	for (const start of new Set(candidates)) {
		const span = defineCaptureSpan(html, start);
		if (!span || from < span[0] || to > span[1]) continue;
		const remaining = html.slice(to, span[1]);
		if (!remaining.replace(/<\/?[^>]*?>/g, '').trim()) return {start, end: ''};
		let end = remaining.slice(0, 80).trim();
		if (end.startsWith('<') && end.includes('>')) end = end.slice(0, end.indexOf('>') + 1);
		if (end && html.slice(...span).toLowerCase().includes(end.toLowerCase())) return {start, end};
	}
	throw new Error('No available start marker captures this selection. Select text within a single definition.');
}
const defineFetch = document.querySelector('#define-fetch');
const defineUrl = controls.find(input => input.dataset.key === 'speak_task_define_url');
defineFetch.addEventListener('mousedown', event => event.preventDefault());
defineFetch.addEventListener('click', async () => {
	if (blockedReason()) return;
	const url = defineUrl.value;
	defineUrl.blur();
	await defineUrlSave;
	if (blockedReason()) return;
	taskRunning = true;
	setInputs();
	defineSource.replaceChildren();
	defineUse.disabled = true;
	groupMessage(defineFetch, 'Fetching sample...', '', {busy: true});
	defineDialog.showModal();
	try {
		const key = url.trim().replace(/^https:\/\//i, '');
		if (!defineSample || defineSample.key !== key || defineSample.generation !== generation) {
			const result = await KeyBindServer.runAction('define-fetch', url, () => {});
			if (result.error || result.state !== 'returned' || !result.sample) throw new Error(result.message || 'KeyBind could not fetch the sample page.');
			const raw = await KeyBindServer.defineSource(result.sample);
			const html = raw.replace(/\r\n|[\r\v\f\u0085\u2028\u2029]/g, '\n');
			defineSample = {key, generation, html, tokens: defineViewTokens(html)};
		}
		if (!defineDialog.open) { groupMessage(defineFetch, 'Sample ready.', '', {temporary: true}); return; }
		const fragment = document.createDocumentFragment();
		for (const [offset, kind, text] of defineSample.tokens) {
			const span = document.createElement('span');
			span.dataset.offset = offset;
			span.className = 'define-' + kind;
			span.textContent = text;
			fragment.append(span);
		}
		defineSource.replaceChildren(fragment);
		groupMessage(defineFetch, 'Sample ready.', '', {temporary: true});
		defineUse.disabled = false;
		if (defineDialog.open) defineSource.focus();
	} catch (error) {
		groupMessage(defineFetch, error.message);
	} finally {
		taskRunning = false;
		setInputs();
	}
});
document.querySelector('#define-cancel').addEventListener('click', () => defineDialog.close());
defineDialog.addEventListener('close', () => document.querySelector('#define-fetch').focus());
let defineBackdropDown = false;
defineDialog.addEventListener('pointerdown', event => {
	const box = defineDialog.getBoundingClientRect();
	defineBackdropDown = event.target === defineDialog && (event.clientX < box.left || event.clientX > box.right || event.clientY < box.top || event.clientY > box.bottom);
});
defineDialog.addEventListener('click', event => {
	if (defineBackdropDown && event.target === defineDialog) defineDialog.close();
	defineBackdropDown = false;
});
// Map a browser selection edge to the cached source, including element edges
// produced by Select All. Non-source selections return null.
function defineSourceOffset(node, offset) {
	if (node === defineSource) {
		const span = defineSource.children[offset] || defineSource.lastElementChild;
		return span ? Number(span.dataset.offset) + (offset < defineSource.children.length ? 0 : span.textContent.length) : null;
	}
	const span = node.nodeType === Node.TEXT_NODE ? node.parentElement : node;
	if (span.parentElement !== defineSource) return null;
	return Number(span.dataset.offset) + (node.nodeType === Node.TEXT_NODE ? offset : offset === 0 ? 0 : span.textContent.length);
}
defineSource.addEventListener('keydown', event => {
	if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 'a') {
		event.preventDefault();
		const range = document.createRange();
		range.selectNodeContents(defineSource);
		const selection = window.getSelection();
		selection.removeAllRanges();
		selection.addRange(range);
	}
});
// Keep the source selection when the action button receives a mouse click.
defineUse.addEventListener('mousedown', event => event.preventDefault());
defineUse.addEventListener('click', async () => {
	if (blockedReason() || !defineSample) return;
	const selection = window.getSelection();
	const range = selection.rangeCount ? selection.getRangeAt(0) : null;
	const from = range ? defineSourceOffset(range.startContainer, range.startOffset) : null;
	const to = range ? defineSourceOffset(range.endContainer, range.endOffset) : null;
	if (from === null || to === null || from === to) {
		groupMessage(defineFetch, 'Select the definition text first.');
		return;
	}
	taskRunning = true;
	setInputs();
	defineUse.disabled = true;
	let fields = [];
	try {
		const result = defineSelectionMarkers(defineSample.html, from, to);
		if (!defineDialog.open) return;
		fields = ['start', 'end'].map(part => {
			const input = controls.find(input => input.dataset.key === 'speak_task_define_' + part);
			input.value = result[part];
			writeDraft(input, input.value);
			return input;
		});
		defineDialog.close();
	} catch (error) {
		groupMessage(defineFetch, error.message);
	} finally {
		taskRunning = false;
		setInputs();
		defineUse.disabled = false;
	}
	// Both drafts are present before either save, so refreshes cannot discard
	// the second marker. Normal per-field save errors remain beside each input.
	for (const input of fields) await saveControl({currentTarget: input});
});
const overlayInput = document.querySelector('#task-overlay-input');
let overlayRow = null;
for (const button of document.querySelectorAll('.runtime-task-edit')) {
	button.addEventListener('mousedown', event => event.preventDefault());
	button.addEventListener('click', () => {
		if (blockedReason()) return;
		overlayRow = button.closest('div').querySelector('[data-key]');
		KeyBindServer.editOverlay({title: button.dataset.title, option: button.dataset.option, value: overlayRow.value, fallback: overlayRow.defaultValue, returnTo: button});
	});
}
overlayInput.addEventListener('option-task-save', () => {
	if (!overlayRow) return;
	overlayRow.value = overlayInput.value;
	const row = overlayRow;
	overlayRow = null;
	KeyBindServer.closeOverlay();
	saveControl({currentTarget: row});
});
const voiceTest = document.querySelector('#voice-test');
voiceTest.addEventListener('mousedown', event => event.preventDefault());
voiceTest.addEventListener('click', async () => {
	groupMessage(voiceTest);
	const blocked = blockedReason();
	if (blocked) { groupMessage(voiceTest, blocked); return; }
	taskRunning = true;
	setInputs();
	groupMessage(voiceTest, 'Starting voice test...', '', {busy: true});
	try {
		const result = await runAction('KeyBind(test_voice)');
		if (result.state !== 'returned' || String(result.value).toLowerCase() !== 'true') throw new Error(result.message || 'Voice test could not start.');
		groupMessage(voiceTest, 'Voice test started.', '', {temporary: true});
	} catch (error) {
		groupMessage(voiceTest, (stopped || disconnected) ? 'Connection lost.' : error.message);
 } finally {
  taskRunning = false;
  setInputs();
 }
});
// Voice test text editor: one text input in an overlay. The Voice row has no
// text control for the test task, so the shared task overlay would show the
// voice name; this edits voice_test_string directly instead.
const voiceEditOverlay = document.createElement('div');
voiceEditOverlay.className = 'report-hotkey-backdrop upper';
voiceEditOverlay.hidden = true;
voiceEditOverlay.innerHTML = '<div class="report-hotkey-dialog task-overlay-dialog" role="dialog" aria-modal="true" aria-labelledby="voice-edit-title">' +
 '<h2 id="voice-edit-title">Edit Voice Test Text</h2>' +
 '<form id="voice-edit-form" aria-label="Voice test text"><div class="server-task-row">' +
 '<input type="text" class="server-task-input" id="voice-edit-input" autocomplete="off" spellcheck="false" aria-label="Voice test text">' +
 '<span class="report-hotkey-buttons"><button type="submit" id="voice-edit-save">Save</button><button type="button" id="voice-edit-cancel">Cancel</button></span></div>' +
 '<output class="server-task-result" role="status" aria-live="polite"></output></form></div>';
document.body.appendChild(voiceEditOverlay);
const voiceEditInput = voiceEditOverlay.querySelector('#voice-edit-input');
const voiceEditOutput = voiceEditOverlay.querySelector('.server-task-result');
const voiceEditButton = document.querySelector('#voice-edit');
function closeVoiceEdit() { voiceEditOverlay.hidden = true; voiceEditButton.focus(); }
voiceEditButton.addEventListener('mousedown', event => event.preventDefault());
voiceEditButton.addEventListener('click', async () => {
 if (blockedReason()) return;
 voiceEditOutput.textContent = '';
 try {
  const data = await send('options?keys=voice_test_string', '', 'GET');
  const found = (data.options || []).find(option => String(option.key).toLowerCase() === 'voice_test_string');
  voiceEditInput.value = found ? String(found.value ?? '') : '';
  voiceEditInput.defaultValue = voiceEditInput.value;
  voiceEditOverlay.hidden = false;
  voiceEditInput.focus();
 } catch (error) { groupMessage(voiceEditButton, error.message); }
});
voiceEditOverlay.querySelector('#voice-edit-cancel').addEventListener('click', closeVoiceEdit);
bindOverlayDismiss(voiceEditOverlay, closeVoiceEdit);
voiceEditOverlay.querySelector('#voice-edit-form').addEventListener('submit', async event => {
 event.preventDefault();
 const blocked = blockedReason();
 if (blocked) { voiceEditOutput.textContent = blocked; return; }
 const value = voiceEditInput.value;
 if (!value.trim() || /[\x00\r\n]/.test(value)) { voiceEditOutput.textContent = 'Enter the spoken sample as one line.'; return; }
 taskRunning = true;
 setInputs();
 voiceEditOutput.textContent = 'Saving...';
 try {
  await savePlain('voice_test_string', value);
  voiceEditInput.defaultValue = value;
  closeVoiceEdit();
  groupMessage(voiceEditButton, 'Saved', '', {temporary: true});
 } catch (error) {
  voiceEditOutput.textContent = (stopped || disconnected) ? 'Connection lost.' : error.message;
 } finally {
  taskRunning = false;
  setInputs();
 }
});
// Run one blocking desktop action with Pick-style status: busy notice,
// Cancelled on false, shared failure text. keep() accepts the result
// value; invoke() posts the request. Returns the result or null.
async function runBlockingAction(button, invoke, keep) {
	const blocked = blockedReason();
	if (blocked) { groupMessage(button, blocked, '', {summary: stopped || disconnected ? 'Offline' : 'Busy'}); return null; }
	taskRunning = true;
	setInputs();
	groupMessage(button, 'Picker Activated', 'KeyBind processing suspended', {busy: true});
	try {
		const result = await invoke();
		if (result.state !== 'returned') throw new Error(result.message || 'The path chooser did not return.');
		if (result.type === 'Bool' && String(result.value).toLowerCase() === 'false') {
			groupMessage(button, 'Cancelled.', '', {temporary: true});
			return null;
		}
		if (result.error || !keep(result)) throw new Error(result.message || 'The path chooser could not return a path.');
		return result;
	} catch (error) {
		groupMessage(button, (stopped || disconnected) ? 'Connection lost. The chooser request was not repeated.' : error.message,
			'', {summary: stopped || disconnected ? 'Offline' : 'Pick failed'});
		return null;
	} finally {
		taskRunning = false;
		setInputs();
	}
}
for (const button of document.querySelectorAll('.path-pick')) {
	button.addEventListener('mousedown', event => event.preventDefault());
	button.addEventListener('click', async () => {
		const input = controls.find(field => field.dataset.key === button.dataset.pathKey);
		const result = await runBlockingAction(button,
			() => KeyBindServer.runAction('pick-path', input.dataset.key + '|' + input.value, () => {}),
			(action) => action.type === 'String' && !!action.value);
		if (result) {
			input.value = result.value;
			await saveControl({currentTarget: input});
		}
	});
}
for (const button of document.querySelectorAll('.io-action')) {
	button.addEventListener('mousedown', event => event.preventDefault());
	button.addEventListener('click', async () => {
		const result = await runBlockingAction(button, () => runAction(`${button.dataset.io}()`), () => true);
		if (result) groupMessage(button);
	});
}
// Preview the row font in the group status while a font control has focus or hover.
for (const input of document.querySelectorAll('[data-kind="font"]')) {
	input.addEventListener('focus', () => showFontSample(input));
	input.addEventListener('mouseenter', () => showFontSample(input));
	input.addEventListener('input', () => showFontSample(input));
	input.addEventListener('change', () => showFontSample(input));
	input.addEventListener('blur', () => hideFontSample(input));
	input.addEventListener('mouseleave', () => { if (document.activeElement !== input) hideFontSample(input); });
}
const idlePick = document.querySelector('#idle-pick');
const idleFile = document.querySelector('#idle-file');
let idleSettled = true;
idlePick.addEventListener('mousedown', event => event.preventDefault());
idlePick.addEventListener('click', () => {
	if (blockedReason()) return;
	idleSettled = false;
	taskRunning = true;
	setInputs();
	groupMessage(idlePick, 'Picker Activated', '', {busy: true});
	idleFile.click();
});
function idleSettle() {
	if (idleSettled) return;
	idleSettled = true;
	taskRunning = false;
	setInputs();
	groupMessage(idlePick);
}
idleFile.addEventListener('change', async () => {
	const file = idleFile.files[0];
	idleFile.value = '';
	idleSettled = true;
	try {
		if (!file) { groupMessage(idlePick); return; }
		const input = controls.find(field => field.dataset.key === 'idle_ignore');
		if (!/\.exe$/i.test(file.name)) { groupMessage(input, 'Choose an .exe program.'); return; }
		const current = input.value.trim();
		input.value = current + (current && !current.endsWith(';') ? ';' : '') + file.name;
		await saveControl({currentTarget: input});
	} finally {
		taskRunning = false;
		setInputs();
	}
});
idleFile.addEventListener('cancel', idleSettle);
window.addEventListener('focus', idleSettle);
document.querySelector('#mail-test').addEventListener('click', testMail);
document.querySelector('#app-list').addEventListener('click', revokeApp);
const appsOverlay = document.querySelector('#apps-overlay');
const appsOpenButton = document.querySelector('#app-access');
let appsReturn = null;
function closeAppsOverlay() {
	appsOverlay.hidden = true;
	if (appsReturn) { appsReturn.focus(); appsReturn = null; }
}
appsOpenButton.addEventListener('mousedown', event => event.preventDefault());
appsOpenButton.addEventListener('click', () => {
	appsReturn = appsOpenButton;
	appsOverlay.hidden = false;
	loadApps().catch(() => {});
});
appsOverlay.addEventListener('mousedown', event => { if (event.target === appsOverlay) closeAppsOverlay(); });
document.addEventListener('keydown', event => { if (event.key === 'Escape' && !appsOverlay.hidden) closeAppsOverlay(); });
const refreshControl = document.querySelector('#refresh');
if (refreshControl) refreshControl.addEventListener('click', () => location.reload());
const footerCommand = document.querySelector('footer [data-task]');
if (footerCommand) {
	footerCommand.tabIndex = 0;
	footerCommand.title ||= 'Click to select this command.';
	footerCommand.addEventListener('click', () => getSelection().selectAllChildren(footerCommand));
	footerCommand.addEventListener('keydown', event => { if (event.key === 'Enter' || event.key === ' ') { event.preventDefault(); getSelection().selectAllChildren(footerCommand); } });
}
// Apply each pushed status/change payload in arrival order. Reconnects load
// full current Options data; ordinary events update only delivered keys.
// Busy edits keep their existing drafts and controls until their action ends.
let optionEventWork = Promise.resolve();
document.addEventListener('keybind-server-update', event => {
	const data = event.detail;
	optionEventWork = optionEventWork.then(async () => {
		disconnected = false;stopped = false;
		if (data.reset) optionsLoaded = false;
		display(data);
		await (optionsLoaded ? applyChanges(data.changes) : loadOptions());
	}).catch(error => {state.textContent = ` ${error.message}`;});
});
armDragging();
setInputs();
})();

// Gradient KeyBind branding, same as the docs pages. Wraps every KeyBind
// word outside controls, toggles from the main title, and remembers the
// choice in a host cookie shared with the docs.
(() => {
if (!document.querySelector('.general-options')) return;
const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, {
	acceptNode(node) {
		if (!/\bKeyBind\b/.test(node.data)) return NodeFilter.FILTER_REJECT;
		return node.parentElement.closest('code[data-task], script, style, textarea, select, button, input, output, svg, math, [contenteditable], .keybind-brand')
			? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT;
	}
});
const nodes = [];
while (walker.nextNode()) nodes.push(walker.currentNode);
for (const node of nodes) {
	const fragment = document.createDocumentFragment();
	let position = 0;
	for (const match of node.data.matchAll(/\bKeyBind\b/g)) {
		fragment.append(node.data.slice(position, match.index));
		const word = document.createElement('span');
		word.className = 'keybind-brand';
		word.textContent = match[0];
		fragment.append(word);
		position = match.index + match[0].length;
	}
	fragment.append(node.data.slice(position));
	node.replaceWith(fragment);
}

// Remember the branding choice across visits and pages on this host.
// Renew the cookie for 400 days; blocked cookies do not prevent toggling.
const preference_key = 'keybind_highlighting';
function SaveHighlightChoice(value) {
	try {
		if (location.protocol === 'http:' || location.protocol === 'https:') {
			document.cookie = preference_key + '=' + value + '; Max-Age=34560000; Path=/; SameSite=Lax' +
				(location.protocol === 'https:' ? '; Secure' : '');
		}
	} catch (_) { /* Storage restrictions must not prevent the page toggle. */ }
}
let saved_choice = null;
try {
	const cookie = document.cookie.split(';').map(item => item.trim()).find(item => item.startsWith(preference_key + '='));
	if (cookie) saved_choice = cookie.slice(preference_key.length + 1);
} catch (_) {}
if (saved_choice === 'on' || saved_choice === 'off') {
	document.body.classList.toggle('keybind-brand-off', saved_choice === 'off');
	SaveHighlightChoice(saved_choice); // Renew the long-lived cookie on visits.
}

// The main title switches the decoration and saves the reader's choice.
const title = document.querySelector('main.sentinel-report h1');
if (!title) return;
title.classList.add('keybind-brand-toggle');
title.setAttribute('role', 'button');
title.tabIndex = 0;
  function UpdateHighlightTitle() {
    const enabled = !document.body.classList.contains('keybind-brand-off');
    const tip = 'Click here to ' + (enabled ? 'disable' : 'enable') + " beautiful 'KeyBind' highlighting";
    title.setAttribute('aria-pressed', String(enabled));
    for (const word of document.querySelectorAll('.keybind-brand')) word.dataset.highlightTip = tip;
  }
// Master switch for every highlighted instance; words outside links and
// clickable controls share it. Link words navigate and text selection
// never toggles. Only branded words in the main title toggle decoration.
function SwitchHighlighting() {
	document.body.classList.toggle('keybind-brand-off');
	SaveHighlightChoice(document.body.classList.contains('keybind-brand-off') ? 'off' : 'on');
	UpdateHighlightTitle();
}
  title.addEventListener('click', event => {
    if (event.target.closest('button') || !event.target.closest('.keybind-brand')) return;
    SwitchHighlighting();
  });
  title.addEventListener('keydown', event => {
    if (event.target !== title) return;
    if (event.key !== 'Enter' && event.key !== ' ') return;
    event.preventDefault();
    SwitchHighlighting();
  });
  document.addEventListener('click', event => {
    const word = event.target.closest('.keybind-brand');
    if (!word || word.closest('a, [data-task], button, .keybind-brand-toggle')) return;
    const selection = window.getSelection();
    if (selection && !selection.isCollapsed) return;
    SwitchHighlighting();
  });
UpdateHighlightTitle();
})();

// Activation report filters and saved scroll position.
(() => {
if (!document.querySelector('#reportBackToTop')) return;
'use strict';
const search = document.querySelector('#search');
const scope = document.querySelector('#scope');
const kind = document.querySelector('#kind');
const state = document.querySelector('#state');
// Keep the current filters, expanded cards and scroll position across a fresh
// server-generated report. History state is consumed once after the reload.
function cardIdentity(card) {
	return JSON.stringify([card.dataset.kind, card.dataset.scope, card.querySelector('h2').textContent]);
}
const restored = history.state?.keybindReport;
if (restored) {
	for (const control of [search, scope, kind, state]) {
		if (control && restored.filters[control.id] !== undefined) control.value = restored.filters[control.id];
	}
	for (const card of document.querySelectorAll('.sentinel-card')) {
		card.querySelector('details').open = restored.open.includes(cardIdentity(card));
	}
	history.replaceState({...history.state, keybindReport: null}, '');
	// Initial server status can change control layout after the first frame.
	// Restore the saved position immediately and once after that first update.
	const restoreReportScroll = () => requestAnimationFrame(() => window.scrollTo(0, restored.scroll));
	restoreReportScroll();
	document.addEventListener('keybind-server-update', restoreReportScroll, {once:true});
}
const refreshControl = document.querySelector('#refresh');
if (refreshControl) refreshControl.addEventListener('click', () => {
	const filters = {};
	for (const control of [search, scope, kind, state]) if (control) filters[control.id] = control.value;
	const open = [...document.querySelectorAll('.sentinel-card')].filter(card => card.querySelector('details').open).map(cardIdentity);
	history.replaceState({...history.state, keybindReport: {filters, open, scroll: window.scrollY}}, '');
	location.reload();
});
function cardText(card) {
	const clone = card.cloneNode(true);
	for (const transient of clone.querySelectorAll('.report-task-editor, .report-task-history, .server-task-result, .report-state-result')) transient.remove();
	return `${clone.textContent} ${[...card.querySelectorAll('.server-task-input')].map(input => input.value).join(' ')}`;
}
function filterCards() {
	let visible = 0;
	const query = search.value.trim().toLocaleLowerCase();
	for (const card of document.querySelectorAll('.sentinel-card')) {
		card.hidden = !!((scope && scope.value && card.dataset.scope !== scope.value) ||
			(kind.value && card.dataset.kind !== kind.value) ||
			(state.value && card.dataset.state !== state.value) ||
			(query && !cardText(card).toLocaleLowerCase().includes(query)));
		if (!card.hidden) visible++;
	}
	document.querySelector('#empty').hidden = visible !== 0;
}
for (const control of [search, scope, kind, state]) {
	if (control) control.addEventListener('input', filterCards);
}
filterCards();
document.addEventListener('report-state-change', filterCards);
// Back-to-top arrow; shows after two viewports so short pages never see it.
const backToTop = document.querySelector('#reportBackToTop');
function updateBackToTop() { backToTop.classList.toggle('show', window.scrollY > window.innerHeight * 2); }
window.addEventListener('scroll', updateBackToTop, {passive:true});
window.addEventListener('resize', updateBackToTop);
updateBackToTop();
backToTop.addEventListener('click', () => window.scrollTo({top:0,behavior:'smooth'}));


})();
// In-page HotKey editor. Recreates the desktop "Edit your HotKey" dialog on
// HotKeys report cards. The Edit button appears on card hover; the dialog
// edits modifiers plus activator and saves through the report action queue
// through KeyBindServer. A successful save reloads the report with filters
// preserved, so the card list, counts and registered controls always match
// the saved configuration.
(() => {
	if (!document.querySelector('#report-hotkey-activators')) return;
	const editButtons = [...document.querySelectorAll('.report-edit:not([data-link])')];
	if (!editButtons.length) return;
	let currentButton = null, currentRaw = "";
	const backdrop = document.createElement('div');
	backdrop.className = 'report-hotkey-backdrop upper';
	backdrop.hidden = true;
	backdrop.innerHTML = '<div class="report-hotkey-dialog" role="dialog" aria-modal="true" aria-labelledby="report-hotkey-title">' +
		'<h2 id="report-hotkey-title">Edit your HotKey</h2>' +
		'<div class="report-hotkey-mods">' +
		'<label><input type="checkbox" data-mod="^">Ctrl</label>' +
		'<label><input type="checkbox" data-mod="!">Alt</label>' +
		'<label><input type="checkbox" data-mod="+">Shift</label>' +
		'<label><input type="checkbox" data-mod="#">Win</label></div>' +
		'<label>Key <select class="report-hotkey-activator">' + document.querySelector('#report-hotkey-activators').content.querySelector('select').innerHTML + '</select></label>' +
		'<p class="report-hotkey-error" role="alert"></p>' +
		'<div class="report-hotkey-buttons"><button type="button" class="report-hotkey-cancel">Cancel</button>' +
		'<button type="button" class="report-hotkey-ok">Save</button></div></div>';
	document.body.appendChild(backdrop);
	const modBoxes = [...backdrop.querySelectorAll('[data-mod]')];
	const activatorSelect = backdrop.querySelector('.report-hotkey-activator');
	const errorOutput = backdrop.querySelector('.report-hotkey-error');
	const okButton = backdrop.querySelector('.report-hotkey-ok');
	const titleHeading = backdrop.querySelector('#report-hotkey-title');
	function setError(message) { errorOutput.textContent = message || ''; }
	function updateOk() { okButton.disabled = !activatorSelect.value; }
	for (const box of modBoxes) box.addEventListener('change', () => { updateOk(); writeHotKeyDraft(); });
	activatorSelect.addEventListener('change', () => { updateOk(); writeHotKeyDraft(); });
	function hotKeyDraftKey(control) { return 'keybind-hotkey-draft|' + control; }
	function writeHotKeyDraft() {
		if (!currentButton) return;
		let mods = '';
		for (const mod of ['^','!','+','#']) if (modBoxes.some(box => box.checked && box.dataset.mod === mod)) mods += mod;
		try { localStorage.setItem(hotKeyDraftKey(currentButton.dataset.control), mods + '|' + activatorSelect.value); } catch (error) {}
	}
	function readHotKeyDraft(control) {
		try { const v = localStorage.getItem(hotKeyDraftKey(control)); return v === null ? undefined : v; } catch (error) { return undefined; }
	}
	function clearHotKeyDraft(control) {
		try { localStorage.removeItem(hotKeyDraftKey(control)); } catch (error) {}
	}
	function canonicalHotKey(text) {
		const mods = (text.match(/^[\^!+#]*/) || [''])[0];
		let ordered = '';
		for (const mod of ['^','!','+','#']) if (mods.includes(mod)) ordered += mod;
		return ordered + text.slice(mods.length);
	}
	function openDialog(button) {
		currentButton = button;
		const raw = button.dataset.hotkey || '';
		currentRaw = raw.replace(/^~/, '');
		const mods = (currentRaw.match(/^[\^!+#]*/) || [''])[0];
		for (const box of modBoxes) box.checked = mods.includes(box.dataset.mod);
		let activator = currentRaw.slice(mods.length);
		const hotKeyDraft = readHotKeyDraft(button.dataset.control);
		if (hotKeyDraft !== undefined) {
			const pipe = hotKeyDraft.indexOf('|');
			if (pipe >= 0) {
				const draftMods = hotKeyDraft.slice(0, pipe);
				for (const box of modBoxes) box.checked = draftMods.includes(box.dataset.mod);
				activator = hotKeyDraft.slice(pipe + 1);
			}
		}
		let matched = false;
		for (const option of activatorSelect.options) if (option.value === activator) { matched = true; break; }
		if (!matched && activator) {
			const custom = document.createElement('option');
			custom.value = activator;
			custom.textContent = activator;
			activatorSelect.appendChild(custom);
		}
		activatorSelect.value = activator;
		titleHeading.textContent = raw[0] === '~' ? 'Edit your HotKey [DISABLED]' : 'Edit your HotKey';
		setError('');
		updateOk();
		backdrop.hidden = false;
		activatorSelect.focus();
	}
	function closeDialog() {
		backdrop.hidden = true;
		setError('');
		if (currentButton) currentButton.focus();
		currentButton = null;
	}
	for (const button of editButtons) button.addEventListener('click', () => openDialog(button));
	backdrop.querySelector('.report-hotkey-cancel').addEventListener('click', () => { if (currentButton) clearHotKeyDraft(currentButton.dataset.control); closeDialog(); });
	backdrop.addEventListener('click', event => { if (event.target === backdrop) closeDialog(); });
	backdrop.addEventListener('keydown', event => { if (event.key === 'Escape') closeDialog(); });
	okButton.addEventListener('click', saveHotKey);
	async function sendHotKey(body, get) {
		const base = (location.protocol === 'http:' && location.hostname === '127.0.0.1') ? new URL('./api/', location.href) : null;
		if (!base) throw new Error('Open this report using its KeyBind report command.');
		const action = get ? `task/${body}` : 'hotkey';
		let response;
		try {
			response = await fetch(new URL(action, base), get ? {method:'GET', mode:'same-origin', cache:'no-store', credentials:'omit', signal:AbortSignal.timeout(5000)}
				: {method:'POST', mode:'same-origin', cache:'no-store', credentials:'omit', headers:{'Content-Type':'text/plain;charset=UTF-8'}, body:String(body), signal:AbortSignal.timeout(5000)});
		} catch (error) {
			throw new Error('KeyBind server is offline. Open the report from KeyBind and try again.');
		}
		const data = await response.json();
		if (!response.ok) throw new Error(data.error || `KeyBindServer HTTP ${response.status}`);
		return data;
	}
	async function runHotKeyEdit(body) {
		let result = await sendHotKey(body, false);
		const id = result.id;
		while (result && ['queued','ready','running'].includes(result.state)) {
			await new Promise(resolve => setTimeout(resolve, 250));
			result = await sendHotKey(id, true);
		}
		return result;
	}
	function setEditing(busy) {
		for (const button of editButtons) button.disabled = busy;
		okButton.disabled = busy || !activatorSelect.value;
		for (const box of modBoxes) box.disabled = busy;
		activatorSelect.disabled = busy;
	}
	async function saveHotKey() {
		const activator = activatorSelect.value;
		if (!activator || okButton.disabled) return;
		let mods = '';
		for (const mod of ['^','!','+','#']) if (modBoxes.some(box => box.checked && box.dataset.mod === mod)) mods += mod;
		const fresh = mods + activator;
		if (canonicalHotKey(currentRaw) === fresh) { closeDialog(); return; }
		setEditing(true);
		setError('Saving...');
		try {
			const gen = currentButton.dataset.generation || '';
			const result = await runHotKeyEdit(`${gen}|${currentButton.dataset.control}|${fresh.length}|${fresh}`);
			if (!result || result.state !== 'returned' || !result.updated) throw new Error((result && result.message) || 'KeyBind rejected the HotKey change. Refresh the report and try again.');
			clearHotKeyDraft(currentButton.dataset.control);
			reloadReport();
		} catch (error) {
			setError(error.message);
		} finally {
			setEditing(false);
			updateOk();
		}
	}
	function reloadReport() {
		const search = document.querySelector('#search');
		const scope = document.querySelector('#scope');
		const kind = document.querySelector('#kind');
		const state = document.querySelector('#state');
		const filters = {};
		for (const control of [search, scope, kind, state]) if (control) filters[control.id] = control.value;
		const open = [...document.querySelectorAll('.sentinel-card')].filter(card => { const details = card.querySelector('details'); return details && details.open; }).map(card => JSON.stringify([card.dataset.kind, card.dataset.scope, card.querySelector('h2').textContent]));
		history.replaceState({...history.state, keybindReport: {filters, open, scroll: window.scrollY}}, '');
		closeDialog();
		location.reload();
	}
})();

// App Usage report charts and filters.
(() => {
if (!document.querySelector('#usage-data')) return;
'use strict';
const data=JSON.parse(document.getElementById('usage-data').textContent);
const byId=id=>document.getElementById(id), search=byId('search'), period=byId('period'), from=byId('from'), through=byId('through');
const dayNumber=value=>Math.floor(Date.parse(value+'T00:00:00Z')/86400000);
const dayText=value=>new Date(value*86400000).toISOString().slice(0,10);
const months=data.months.slice().sort(),monthCache=new Map(),monthLoads=new Map();
const latest=months.length?months[months.length-1]:data.today.slice(0,7);
const today=dayNumber(data.today),first=months.length?dayNumber(months[0]+'-01'):today;
const last=months.length?Math.min(today,Date.UTC(Number(latest.slice(0,4)),Number(latest.slice(5,7)),0)/86400000):today;
for(const control of [from,through]){control.min=dayText(first);control.max=dayText(last);}
let request=0,revision=0,stateMonth=data.today.slice(0,7);
window.KeyBindAppUsage=(month,rows,metadata={})=>{
 if((!months.includes(month)&&month!==stateMonth)||!Array.isArray(rows))return;
 const totals=new Map();
 for(const row of rows){
  if(!Array.isArray(row)||row.length!==3)return;
  const [date,path,ms]=row;
  if(typeof date!=='string'||!/^\d{4}-\d{2}-\d{2}$/.test(date)||date.slice(0,7)!==month||!Number.isFinite(dayNumber(date))||dayText(dayNumber(date))!==date||typeof path!=='string'||!path||!Number.isSafeInteger(ms)||ms<0)return;
  totals.set(date+'\t'+path.toLocaleLowerCase(),row);
 }
 monthCache.set(month,Array.from(totals.values()));
 if(month===stateMonth)data.monitoring=metadata?.monitoring==='enabled'?true:metadata?.monitoring==='disabled'?false:null;
};
// Combine versions of one packaged executable without merging other apps.
// Reads the grouping preferences above; takes the recorded executable path.
// Returns a case-insensitive key and display path. Package identity includes
// its install root, name, publisher and relative executable path; version,
// architecture and resource ID are omitted. Unrecognised or excluded paths
// retain their full identity. render() calls this for each matching record.
function UsageAppIdentity(path){
	const full_path=path.replace(/\//g,'\\'),match=full_path.match(/^(.*\\WindowsApps\\)([^\\]+)\\(.+)$/i);
	if(APP_USAGE_GROUP_PACKAGES&&match){
		const package_parts=match[2].match(/^([^_]+)_\d+\.\d+\.\d+\.\d+_([^_]+)_([^_]*)_([a-z0-9]{13})$/i);
		if(package_parts){
			const package_family=package_parts[1]+'_'+package_parts[4];
			if(!APP_USAGE_PACKAGE_EXCEPTIONS.some(exception=>exception.toLowerCase()===package_family.toLowerCase())){
				const display_path=match[1]+package_family+'\\'+match[3];
				return {key:display_path.toLowerCase(),path:display_path};
			}
		}
	}
	return {key:full_path.toLowerCase(),path};
}
function loadMonth(month){
 if(monthCache.has(month))return Promise.resolve();
 if(monthLoads.has(month))return monthLoads.get(month);
 const pending=new Promise((resolve,reject)=>{
  const script=document.createElement('script');script.src=data.stem+'.'+month+'.js?refresh='+revision;script.dataset.month=month;
  const finish=error=>{script.remove();if(error)reject(new Error('Could not load usage data for '+month+'. Check that its .js file is present and valid, then change a filter to retry.'));else resolve();};
  script.onload=()=>finish(!monthCache.has(month));script.onerror=()=>finish(true);document.head.append(script);
 }).finally(()=>monthLoads.delete(month));
 monthLoads.set(month,pending);return pending;
}
let view='totals';
const sorts={totals:{sort:'time',direction:-1},daily:{sort:'name',direction:-1}};
const weekday=new Intl.DateTimeFormat(undefined,{weekday:'long',timeZone:'UTC'});
function duration(ms){const minutes=Math.floor(ms/60000), hours=Math.floor(minutes/60);return hours?hours.toLocaleString()+'h '+String(minutes%60).padStart(2,'0')+'m':minutes+'m'+(minutes===0&&ms>0?' '+Math.floor(ms/1000)+'s':'');}
function spanLabel(low,high){const days=dayNumber(high)-dayNumber(low)+1;if(days<45)return days+(days===1?' day':' days');const months=(Number(high.slice(0,4))-Number(low.slice(0,4)))*12+(Number(high.slice(5,7))-Number(low.slice(5,7)))+1;return months+(months===1?' month':' months');}
function selectPeriod(){let start=today;switch(period.value){case'all':start=first;break;case'week':start=today-((new Date(today*86400000).getUTCDay()+6)%7);break;case'month':start=dayNumber(data.today.slice(0,8)+'01');break;case'year':start=dayNumber(data.today.slice(0,4)+'-01-01');break;case'custom':return;case'today':break;default:start=today-Number(period.value)+1;}from.value=dayText(Math.max(first,Math.min(last,start)));through.value=dayText(last);render();}
async function render(){
 const ticket=++request,daily=view==='daily',{sort,direction}=sorts[view];
 const low=from.value||dayText(first),high=through.value||dayText(last),query=search.value.trim().toLocaleLowerCase(),totals=new Map(),days=new Map();
 const needed=months.filter(month=>month>=low.slice(0,7)&&month<=high.slice(0,7));
 if(needed.some(month=>!monthCache.has(month))){
  byId('apps').replaceChildren();byId('apps').setAttribute('aria-busy','true');
  byId('total').textContent='...';byId('count-label').textContent='Applications';byId('count').textContent='...';byId('count').title='';byId('range').textContent=low+' to '+high+' ('+spanLabel(low,high)+')';
  byId('empty').textContent='Loading usage data...';byId('empty').hidden=false;
 }
 const stateReady=loadMonth(stateMonth).catch(()=>{data.monitoring=null;});
 const loaded = await Promise.allSettled(needed.map(loadMonth));
 await stateReady;
 const failure = loaded.find(month => month.status === 'rejected');
 if (failure && loaded.every(month => month.status === 'rejected')) {
  const error = failure.reason;
  if(ticket!==request)return;
  updateMonitoring();
  byId('apps').setAttribute('aria-busy','false');byId('total').textContent='Unavailable';byId('count').textContent='Unavailable';byId('empty').textContent=error.message;byId('empty').hidden=false;return;
 }
 if(ticket!==request)return;
 updateMonitoring();
 byId('apps').setAttribute('aria-busy','false');byId('empty').textContent='No recorded usage matches these filters.';
 for(const month of needed)for(const [date,path,ms] of (monthCache.get(month) || [])){
  if(date<low||date>high)continue;
  if(query&&!path.toLocaleLowerCase().includes(query))continue;
  const identity=UsageAppIdentity(path),key=identity.key,old=totals.get(key);
  const recordedPath=path.replace(/\//g,'\\');
  if(old){old.ms+=ms;old.paths.add(recordedPath);}else totals.set(key,{path:identity.path,name:path.split(/[/\\]/).pop()||path,ms,paths:new Set([recordedPath])});
  days.set(date,(days.get(date)||0)+ms);
 }
 const total=Array.from(totals.values()).reduce((sum,row)=>sum+row.ms,0);
 let rows;
 if(daily){
  rows=[];
  for(let day=dayNumber(low),end=dayNumber(high);day<=end;day++){
   const date=dayText(day);rows.push({name:date,path:weekday.format(new Date(day*86400000)),ms:days.get(date)||0});
  }
 }else rows=Array.from(totals.values());
 rows.sort((a,b)=>{const result=sort==='name'?a.name.localeCompare(b.name,undefined,{sensitivity:'base'}):a.ms-b.ms;return result*direction||(daily?a.name.localeCompare(b.name):a.path.localeCompare(b.path));});
 const peak=rows.reduce((maximum,row)=>Math.max(maximum,row.ms),0),fragment=document.createDocumentFragment();
 for(const row of rows){
  const li=document.createElement('li');li.className='app-row';const fraction=total?row.ms/total*100:0;
  const bar=document.createElement('meter');bar.className='usage-bar';bar.min=0;bar.max=daily?(peak||1):100;bar.value=daily?row.ms:fraction;bar.setAttribute('aria-label',daily?'Usage relative to busiest day':'Share of selected usage');
  const name=document.createElement('span');name.className='name';name.textContent=row.name;const path=document.createElement('span');path.className='path';path.textContent=row.path;name.append(path);
  if(!daily&&row.paths.size>1){
   const details=document.createElement('details'),summary=document.createElement('summary');
   summary.textContent=row.paths.size+' recorded paths';details.className='path';details.append(summary);
   for(const recorded_path of Array.from(row.paths).sort()){
    const entry=document.createElement('div');entry.textContent=recorded_path;details.append(entry);
   }
   name.append(details);
  }
  const time=document.createElement('span');time.className='duration';time.textContent=duration(row.ms);time.title=(row.ms/3600000).toFixed(3)+' hours';
  const share=document.createElement('span');share.className='share';share.textContent=fraction>0&&fraction<0.005?'<0.01%':fraction.toFixed(fraction>0&&fraction<0.05?2:1)+'%';li.append(bar,name,time,share);fragment.append(li);
 }
 byId('apps').replaceChildren(fragment);byId('apps').setAttribute('aria-label',(daily?'Daily usage':'Applications')+' sorted by '+(sort==='name'?(daily?'date':'name'):'time spent')+', '+(direction<0?'descending':'ascending'));
 const viewing=query&&totals.size===1?totals.values().next().value:null;
 byId('count-label').textContent=viewing?'Viewing':'Applications';byId('count').textContent=viewing?viewing.name:totals.size.toLocaleString();byId('count').title=viewing?viewing.path:'';
 byId('total').textContent=duration(total);byId('range').textContent=low+' to '+high+' ('+spanLabel(low,high)+')';byId('empty').hidden=rows.length!==0;
 document.querySelectorAll('[data-view]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.view===view)));
 document.querySelectorAll('[data-sort]').forEach(button=>{
  const active=button.dataset.sort===sort,label={name:daily?'Date':'Application',time:'Time spent',share:'Share'}[button.dataset.sort];
  button.setAttribute('aria-pressed',String(active));button.textContent=label;
  if(active){
   const arrow=document.createElement('span');arrow.className='usage-sort-direction';
   arrow.textContent=direction<0?'\u00a0\u25BC':'\u00a0\u25B2';arrow.setAttribute('aria-hidden','true');button.append(arrow);
  }
 });
 return true;
}
// Reload saved monthly data without resetting filters, dates, view or sorts.
// Waits for pending includes, clears monthCache and changes the script URL to
// bypass cached responses. Resolves without a value after render() finishes;
// the button stays disabled until then, including failed loads.
async function refreshUsage(){
 const button=byId('refresh');button.disabled=true;
 try{
  while(monthLoads.size)await Promise.allSettled(monthLoads.values());
  const clock=new Date();stateMonth=clock.getFullYear()+'-'+String(clock.getMonth()+1).padStart(2,'0');
  monthCache.clear();revision++;
  await render();
 }finally{button.disabled=false;}
}
// Display the current month's monitoring flag; archived flags are ignored.
// Reads data.monitoring (true, false or null) and updates panel classes and
// static HTML messages. Returns no value. Setup and completed renders call it.
function updateMonitoring(){
 const enabled=data.monitoring;
 byId('monitoring').classList.toggle('off',enabled!==true);
 byId('monitoring-state').textContent=enabled===null?'Monitoring state unavailable':enabled?'Monitoring enabled':'Monitoring disabled';
 byId('monitoring-detail').innerHTML=enabled===null?'KeyBind monitoring state could not be read. Displayed usage is from the saved monthly files.':enabled?'KeyBind was recording app usage when this report was created.':'KeyBind was not recording app usage when this report was created.<br>Archived usage data below. Enable app usage monitoring in Config &gt; Options &gt; General to enable recording.';
}
updateMonitoring();
byId('refresh').addEventListener('click',refreshUsage);
search.value=data.filter;search.addEventListener('input',render);period.addEventListener('change',selectPeriod);
for(const control of [from,through])control.addEventListener('change',()=>{if(!control.validity.valid)return;period.value='custom';render();});
document.querySelectorAll('[data-sort]').forEach(button=>button.addEventListener('click',()=>{const active=sorts[view],next=button.dataset.sort;active.direction=active.sort===next?-active.direction:next==='name'?1:-1;active.sort=next;render();}));
document.querySelectorAll('[data-view]').forEach(button=>button.addEventListener('click',()=>{view=button.dataset.view;render();}));
selectPeriod();

})();
