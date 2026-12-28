'use strict';
'require view';
'require form';
'require uci';
'require fs';
'require ui';
'require poll';

function formatSensorLabel(name) {
	if (name === 'cpu-thermal') return 'CPU';
	if (name === 'wcss-phya0-thermal') return '板载 Wi-Fi A0';
	if (name === 'wcss-phya1-thermal') return '板载 Wi-Fi A1';
	const m = /^ath11k_hwmon\((hwmon\d+)\)$/.exec(name);
	if (m) return '射频 ' + m[1];
	return name;
}

function validateHHMM(section_id, value, allow24) {
	if (!value) return '请输入时间（格式 HH:MM）';
	const re = allow24 ? /^([01]\d|2[0-3]):[0-5]\d$|^24:00$/ : /^([01]\d|2[0-3]):[0-5]\d$/;
	if (!re.test(value.trim())) {
		return allow24 ? '时间格式无效，请输入 00:00–24:00（例如 23:00）' : '时间格式无效，请输入 00:00–23:59（例如 08:00）';
	}
	return true;
}

return view.extend({
	load: function() {
		return Promise.all([
			uci.load('usb-fan'),
			this.fetchRuntime()
		]);
	},

	fetchRuntime: function() {
		return Promise.all([
			fs.exec('/usr/bin/usb-fan-ctrl', ['json']),
			fs.exec('/usr/bin/usb-fan-ctrl', ['logs'])
		]).then(function(results) {
			let state = null;
			if (results[0] && results[0].stdout) {
				try {
					state = JSON.parse(results[0].stdout.trim());
				} catch (e) {
					state = null;
				}
			}
			const logs = (results[1] && results[1].stdout) ? results[1].stdout.trim() : '';
			return { state: state, logs: logs };
		}).catch(function() {
			return { state: null, logs: '' };
		});
	},

	updateRuntimeUI: function(runtime) {
		const state = runtime && runtime.state ? runtime.state : null;
		const badgeEl = document.getElementById('usbfan-status-badge');
		const modeEl = document.getElementById('usbfan-mode-pill');
		const summaryEl = document.getElementById('usbfan-summary-line');
		const sensorsEl = document.getElementById('usbfan-sensors-grid');
		const logsEl = document.getElementById('usbfan-logs-pre');

		if (logsEl) {
			logsEl.textContent = (runtime && runtime.logs) ? runtime.logs : '暂无启停日志记录。';
		}

		if (!state) {
			if (badgeEl) {
				badgeEl.textContent = '● 状态读取失败';
				badgeEl.style.backgroundColor = '#6b7280';
			}
			if (modeEl) modeEl.textContent = '请检查 usb-fan-ctrl 服务';
			return;
		}

		if (badgeEl) {
			if (state.fan_on) {
				badgeEl.textContent = '● 运行中 · USB 5V 已通电';
				badgeEl.style.backgroundColor = '#16a34a';
			} else {
				badgeEl.textContent = '● 已关闭 · USB 5V 已断电';
				badgeEl.style.backgroundColor = '#64748b';
			}
		}

		if (modeEl) {
			if (!state.enabled) {
				modeEl.textContent = '温控已停用 · USB 常供电';
				modeEl.style.backgroundColor = 'rgba(234, 179, 8, 0.2)';
				modeEl.style.color = '#eab308';
			} else if (state.mode === 'force_on') {
				modeEl.textContent = '⚡ 强制开风扇（已锁定）';
				modeEl.style.backgroundColor = 'rgba(22, 163, 74, 0.22)';
				modeEl.style.color = '#4ade80';
			} else if (state.mode === 'force_off') {
				modeEl.textContent = '⏸ 强制关风扇（已锁定）';
				modeEl.style.backgroundColor = 'rgba(220, 38, 38, 0.22)';
				modeEl.style.color = '#f87171';
			} else if (state.schedule_enabled && !state.in_schedule) {
				modeEl.textContent = '🌙 非生效时段 · 自动静音';
				modeEl.style.backgroundColor = 'rgba(148, 163, 184, 0.2)';
				modeEl.style.color = '#cbd5e1';
			} else if (state.service_running) {
				modeEl.textContent = '🤖 自动控制中';
				modeEl.style.backgroundColor = 'rgba(59, 130, 246, 0.2)';
				modeEl.style.color = '#60a5fa';
			} else {
				modeEl.textContent = '后台服务未运行';
				modeEl.style.backgroundColor = 'rgba(220, 38, 38, 0.2)';
				modeEl.style.color = '#f87171';
			}
		}

		const modeBtnMeta = {
			'force_on': '⚡ 强制开风扇',
			'force_off': '⏸ 强制关风扇',
			'auto': '🤖 自动控制'
		};
		const activeMode = state.enabled ? (state.mode || 'auto') : '';
		const modeKeys = ['force_on', 'force_off', 'auto'];
		for (let i = 0; i < modeKeys.length; i++) {
			const k = modeKeys[i];
			const btn = document.getElementById('usbfan-btn-' + k);
			if (!btn) continue;
			const isActive = (activeMode === k);
			btn.textContent = modeBtnMeta[k] + (isActive ? ' [当前]' : '');
			btn.style.boxShadow = isActive ? '0 0 0 2px rgba(255,255,255,0.75), 0 2px 8px rgba(0,0,0,0.35)' : 'none';
			btn.style.opacity = isActive ? '1' : '0.82';
		}

		if (summaryEl) {
			const schedText = state.schedule_enabled
				? ('生效时段 ' + state.start_time + '–' + state.end_time + (state.in_schedule ? '（当前在时段内）' : '（当前在时段外）'))
				: '全天生效（00:00–24:00）';
			summaryEl.textContent = '当前最高温度：' + Number(state.max_temp).toFixed(1) + '°C（' + formatSensorLabel(state.max_source) +
				'） · 策略：≥ ' + state.on_temp + '°C 开 / ≤ ' + state.off_temp + '°C 关 · 每 ' + state.interval +
				's 检测 · ' + schedText + ' · 路由器时间 ' + state.now_time + ' · GPIO22: ' + state.gpio22;
		}

		if (sensorsEl && Array.isArray(state.sensors)) {
			while (sensorsEl.firstChild) {
				sensorsEl.removeChild(sensorsEl.firstChild);
			}
			for (let i = 0; i < state.sensors.length; i++) {
				const item = state.sensors[i];
				const t = Number(item.temp);
				const isHot = (t >= state.on_temp);
				const isMax = (item.name === state.max_source);
				const borderColor = isHot
					? 'rgba(239, 68, 68, 0.65)'
					: (isMax ? 'rgba(59, 130, 246, 0.65)' : 'rgba(148, 163, 184, 0.25)');
				const bgColor = isHot
					? 'rgba(239, 68, 68, 0.14)'
					: (isMax ? 'rgba(59, 130, 246, 0.14)' : 'rgba(148, 163, 184, 0.08)');
				sensorsEl.appendChild(E('div', {
					'style': 'padding: 8px 12px; border-radius: 8px; border: 1px solid ' + borderColor + '; background: ' + bgColor + '; min-width: 118px;'
				}, [
					E('div', { 'style': 'font-size: 12px; opacity: 0.78;' }, [formatSensorLabel(item.name) + (isMax ? ' ★' : '')]),
					E('div', { 'style': 'font-size: 16px; font-weight: bold; margin-top: 2px;' }, [t.toFixed(1) + '°C'])
				]));
			}
		}
	},

	runAction: function(action) {
		const self = this;
		const hintEl = document.getElementById('usbfan-action-hint');
		const btns = document.querySelectorAll('.usbfan-action-btn');
		for (let i = 0; i < btns.length; i++) {
			btns[i].setAttribute('disabled', 'true');
		}
		if (hintEl) {
			const busyMap = {
				'force_on': '正在切换为【强制开风扇】...',
				'force_off': '正在切换为【强制关风扇】...',
				'auto': '正在切换为【自动控制】...',
				'refresh': '正在刷新...'
			};
			hintEl.textContent = busyMap[action] || '正在执行...';
			hintEl.style.color = '#60a5fa';
		}
		const execArgs = (action === 'refresh') ? ['status'] : ['mode', action];
		return fs.exec('/usr/bin/usb-fan-ctrl', execArgs).then(function(res) {
			if (res && res.code !== 0) {
				throw new Error((res.stderr || res.stdout || ('退出码 ' + res.code)).trim());
			}
			return self.fetchRuntime();
		}).then(function(runtime) {
			self.updateRuntimeUI(runtime);
			if (action !== 'refresh') {
				const enCb = document.querySelector('input[type="checkbox"][id*="enabled"]');
				if (enCb && enCb.id.indexOf('schedule_enabled') === -1 && !enCb.checked) {
					enCb.checked = true;
				}
			}
			if (hintEl) {
				if (action === 'force_on') {
					hintEl.textContent = '✔ 已切换为【强制开风扇】，将保持常开不受温度和时段影响';
					hintEl.style.color = '#4ade80';
				} else if (action === 'force_off') {
					hintEl.textContent = '✔ 已切换为【强制关风扇】，将保持关闭不受温度影响';
					hintEl.style.color = '#f87171';
				} else if (action === 'auto') {
					hintEl.textContent = '✔ 已切换为【自动控制】，按设定温度与生效时段自动启停';
					hintEl.style.color = '#60a5fa';
				} else {
					hintEl.textContent = '✔ 已刷新实时状态';
					hintEl.style.color = '#60a5fa';
				}
			}
		}).catch(function(err) {
			if (hintEl) {
				hintEl.textContent = '✖ 操作失败：' + err;
				hintEl.style.color = '#ef4444';
			}
		}).finally(function() {
			for (let i = 0; i < btns.length; i++) {
				btns[i].removeAttribute('disabled');
			}
		});
	},

	render: function(data) {
		const self = this;
		const runtime = (data && data[1]) ? data[1] : { state: null, logs: '' };

		const warningBanner = E('div', {
			'class': 'alert-message warning',
			'style': 'margin-bottom: 14px; padding: 12px 14px; border-radius: 8px; line-height: 1.6; border-left: 4px solid #f59e0b; background: rgba(245, 158, 11, 0.12);'
		}, [
			E('strong', {}, ['⚠ 供电风险提醒：']),
			'本功能会直接切断/恢复路由器 USB 口的 5V 供电（GPIO 22）。请确保该 USB 口仅接散热风扇，不要通过分线器同时接入 U 盘或移动硬盘，以免断电导致掉盘或数据损坏。停用「启用自动温控」后会自动恢复 USB 正常 5V 供电。'
		]);

		const statusCard = E('div', { 'class': 'cbi-section', 'style': 'padding: 16px;' }, [
			E('div', { 'style': 'display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 10px; margin-bottom: 12px;' }, [
				E('h3', { 'style': 'margin: 0;' }, ['实时运行状态']),
				E('div', { 'style': 'display: flex; align-items: center; flex-wrap: wrap; gap: 8px;' }, [
					E('span', {
						'id': 'usbfan-mode-pill',
						'style': 'display: inline-block; padding: 4px 12px; border-radius: 999px; font-size: 12px; font-weight: 600;'
					}, ['读取中...']),
					E('span', {
						'id': 'usbfan-status-badge',
						'style': 'display: inline-block; padding: 5px 14px; border-radius: 999px; font-size: 13px; font-weight: bold; color: #fff; background-color: #64748b;'
					}, ['● 读取中...'])
				])
			]),
			E('div', {
				'id': 'usbfan-summary-line',
				'style': 'font-size: 13px; opacity: 0.88; line-height: 1.6; margin-bottom: 12px;'
			}, ['正在读取温度与供电状态...']),
			E('div', {
				'id': 'usbfan-sensors-grid',
				'style': 'display: flex; flex-wrap: wrap; gap: 10px; margin-bottom: 14px;'
			}, []),
			E('div', { 'style': 'display: flex; flex-wrap: wrap; gap: 10px; align-items: center;' }, [
				E('button', {
					'id': 'usbfan-btn-force_on',
					'class': 'btn cbi-button usbfan-action-btn',
					'style': 'background-color: #16a34a !important; border-color: #16a34a !important; color: #fff !important; font-weight: bold;',
					'click': ui.createHandlerFn(self, function() { return self.runAction('force_on'); })
				}, ['⚡ 强制开风扇']),
				E('button', {
					'id': 'usbfan-btn-force_off',
					'class': 'btn cbi-button usbfan-action-btn',
					'style': 'background-color: #dc2626 !important; border-color: #dc2626 !important; color: #fff !important; font-weight: bold;',
					'click': ui.createHandlerFn(self, function() { return self.runAction('force_off'); })
				}, ['⏸ 强制关风扇']),
				E('button', {
					'id': 'usbfan-btn-auto',
					'class': 'btn cbi-button usbfan-action-btn',
					'style': 'background-color: #2563eb !important; border-color: #2563eb !important; color: #fff !important; font-weight: bold;',
					'click': ui.createHandlerFn(self, function() { return self.runAction('auto'); })
				}, ['🤖 自动控制']),
				E('button', {
					'class': 'btn cbi-button cbi-button-neutral usbfan-action-btn',
					'click': ui.createHandlerFn(self, function() { return self.runAction('refresh'); })
				}, ['🔄 立即刷新'])
			]),
			E('div', {
				'id': 'usbfan-action-hint',
				'style': 'font-size: 12px; min-height: 18px; margin-top: 8px;'
			}, [''])
		]);

		const m = new form.Map('usb-fan', 'USB 散热风扇', '通过雅典娜 AX6600 板载 USB 5V 供电开关（GPIO 22）按 CPU / Wi-Fi 最高温度自动启停 USB 风扇。');
		const s = m.section(form.NamedSection, 'general', 'general', '温控参数设置');
		s.anonymous = false;
		s.addremove = false;

		let o;
		o = s.option(form.Flag, 'enabled', '启用自动温控', '关闭后停止后台温控并自动恢复 USB 正常 5V 供电（可用于插 U 盘或让风扇常转）。');
		o.rmempty = false;
		o.default = '0';

		o = s.option(form.Value, 'on_temp', '开启温度上限 (°C)', '当 CPU 或任意 Wi-Fi 传感器最高温度 ≥ 此值时自动通电开启风扇。');
		o.datatype = 'range(35,95)';
		o.default = '70';
		o.rmempty = false;
		o.validate = function(section_id, value) {
			const onVal = Number(value);
			const offRaw = this.section.formvalue(section_id, 'off_temp');
			const offVal = Number(offRaw);
			if (!isNaN(onVal) && !isNaN(offVal) && onVal <= offVal) {
				return '开启温度上限必须大于关闭温度下限';
			}
			return true;
		};

		o = s.option(form.Value, 'off_temp', '关闭温度下限 (°C)', '当 CPU 及所有 Wi-Fi 传感器最高温度 ≤ 此值时自动断电关闭风扇。');
		o.datatype = 'range(30,90)';
		o.default = '55';
		o.rmempty = false;
		o.validate = function(section_id, value) {
			const offVal = Number(value);
			const onRaw = this.section.formvalue(section_id, 'on_temp');
			const onVal = Number(onRaw);
			if (!isNaN(onVal) && !isNaN(offVal) && offVal >= onVal) {
				return '关闭温度下限必须小于开启温度上限';
			}
			return true;
		};

		o = s.option(form.Value, 'interval', '检测间隔 (秒)', '每隔多少秒检查一次温度与生效时间（推荐 15–60 秒）。');
		o.datatype = 'range(5,600)';
		o.default = '30';
		o.rmempty = false;

		o = s.option(form.Flag, 'schedule_enabled', '启用生效时间段', '关闭则全天 00:00–24:00 生效；开启后仅在设定时段内按温度自动启停，时段外自动关闭风扇静音。');
		o.rmempty = false;
		o.default = '0';

		o = s.option(form.Value, 'start_time', '生效开始时间', '格式 HH:MM（24 小时制），例如 08:00；开始时间大于结束时间时自动按跨天处理（如 22:00–08:00）。');
		o.default = '08:00';
		o.placeholder = '08:00';
		o.depends('schedule_enabled', '1');
		o.validate = function(section_id, value) {
			if (this.section.formvalue(section_id, 'schedule_enabled') !== '1') return true;
			return validateHHMM(section_id, value, false);
		};

		o = s.option(form.Value, 'end_time', '生效结束时间', '格式 HH:MM（24 小时制），例如 23:00 或 24:00。');
		o.default = '23:00';
		o.placeholder = '23:00';
		o.depends('schedule_enabled', '1');
		o.validate = function(section_id, value) {
			if (this.section.formvalue(section_id, 'schedule_enabled') !== '1') return true;
			return validateHHMM(section_id, value, true);
		};

		const logCard = E('div', { 'class': 'cbi-section', 'style': 'padding: 16px; margin-top: 14px;' }, [
			E('h3', { 'style': 'margin: 0 0 10px 0;' }, ['最近启停日志（每 5 秒自动刷新）']),
			E('pre', {
				'id': 'usbfan-logs-pre',
				'style': 'padding: 12px; background: rgba(0,0,0,0.2); border-radius: 6px; font-family: monospace; font-size: 12px; line-height: 1.55; max-height: 220px; overflow-y: auto; white-space: pre-wrap; margin: 0;'
			}, ['加载中...'])
		]);

		return m.render().then(function(mapNode) {
			const header = mapNode.querySelector('h2');
			const descr = mapNode.querySelector('.cbi-map-descr');
			const insertAnchor = descr || header;
			if (insertAnchor && insertAnchor.parentNode) {
				insertAnchor.parentNode.insertBefore(statusCard, insertAnchor.nextSibling);
				insertAnchor.parentNode.insertBefore(warningBanner, statusCard);
			} else {
				mapNode.insertBefore(statusCard, mapNode.firstChild);
				mapNode.insertBefore(warningBanner, statusCard);
			}
			mapNode.appendChild(logCard);

			window.setTimeout(function() {
				self.updateRuntimeUI(runtime);
			}, 0);

			poll.add(function() {
				return self.fetchRuntime().then(function(rt) {
					self.updateRuntimeUI(rt);
				});
			}, 5);

			return mapNode;
		});
	}
});
