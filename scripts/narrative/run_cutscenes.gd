extends RefCounted

const CUTSCENES: Dictionary = {
	&"supervisor_intro": {
		"right_actor": &"supervisor",
		"background": "res://assets/narrative/run_cutscenes/fundo-caldeira.png",
		"boss_intro": {
			"name": "SUPERVISOR-CALDEIRA",
			"epithet": "CAPATAZ DA CALDEIRA",
		},
		"lines": [
			{"speaker": "SUPERVISOR", "speaker_key": &"supervisor", "portrait": "res://assets/enemy/supervisor/supervisor-dialogue-portrait.png", "text": "Sou capataz de Pendergast nesta caldeira."},
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "O pacote precisa chegar ao prefeito."},
			{"speaker": "FAÍSCA", "speaker_key": &"faisca", "portrait": "res://assets/narrative/tutorial/faisca-portrait.png", "text": "E esta caldeira precisa de uma revisão urgente."},
			{"speaker": "SUPERVISOR", "speaker_key": &"supervisor", "portrait": "res://assets/enemy/supervisor/supervisor-dialogue-portrait.png", "text": "A subida acaba aqui, carteiro."},
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "Então vou ter de abrir caminho."},
		],
	},
	&"floor2_arrival": {
		"right_actor": &"iris",
		"background": "res://assets/narrative/run_cutscenes/fundo-subestacao.png",
		"lines": [
			{"speaker": "ÍRIS • RÁDIO", "speaker_key": &"iris", "portrait": "res://assets/narrative/iris_workshop/iris-portrait.png", "text": "Ampère, Íris aqui, da manutenção."},
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "A manutenção vai até tão alto assim?"},
			{"speaker": "ÍRIS • RÁDIO", "speaker_key": &"iris", "portrait": "res://assets/narrative/iris_workshop/iris-portrait.png", "text": "A Subestação de Relés distribui energia por este andar."},
			{"speaker": "FAÍSCA", "speaker_key": &"faisca", "portrait": "res://assets/narrative/tutorial/faisca-portrait.png", "text": "Três relés e um cheiro de curto. Está familiar."},
			{"speaker": "ÍRIS • RÁDIO", "speaker_key": &"iris", "portrait": "res://assets/narrative/iris_workshop/iris-portrait.png", "text": "O Regente de Cobre comanda os três relés no alto."},
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "Entendido. O pacote segue lacrado."},
		],
	},
	&"regente_intro": {
		"right_actor": &"regente",
		"show_iris_radio": true,
		"background": "res://assets/narrative/run_cutscenes/fundo-subestacao.png",
		"boss_intro": {
			"name": "REGENTE DE COBRE",
			"epithet": "SENHOR DOS RELÉS",
		},
		"lines": [
			{"speaker": "REGENTE DE COBRE", "speaker_key": &"regente", "portrait": "regente_hud", "text": "Sou o Regente de Cobre. Estes relés me protegem."},
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "Vim só entregar o pacote ao prefeito."},
			{"speaker": "FAÍSCA", "speaker_key": &"faisca", "portrait": "res://assets/narrative/tutorial/faisca-portrait.png", "text": "Sem os três relés, a blindagem cai."},
			{"speaker": "ÍRIS • RÁDIO", "speaker_key": &"iris", "portrait": "res://assets/narrative/iris_workshop/iris-portrait.png", "text": "Use a bola ou devolva os rebites contra eles."},
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "Entendido. Íris, segura o rádio."},
		],
	},
	&"pendergast_intro": {
		"right_actor": &"pendergast",
		"show_iris_radio": true,
		"background": "res://assets/narrative/run_cutscenes/fundo-topo-torre.png",
		"boss_intro": {
			"name": "PENDERGAST",
			"epithet": "CHEFE DOS CAPANGAS",
		},
		"lines": [
			{"speaker": "PENDERGAST", "speaker_key": &"pendergast", "portrait": "res://assets/boss/pendergast/pendergast-portrait.png", "text": "O carteiro que atravessou meus capatazes."},
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "A entrega vai para o prefeito. Saia da frente."},
			{"speaker": "FAÍSCA", "speaker_key": &"faisca", "portrait": "res://assets/narrative/tutorial/faisca-portrait.png", "text": "Raquete gigante. Núcleo exposto quando ele erra."},
			{"speaker": "ÍRIS • RÁDIO", "speaker_key": &"iris", "portrait": "res://assets/narrative/iris_workshop/iris-portrait.png", "text": "Na segunda fase, faça a bola tocar um refletor antes de atingir o núcleo."},
			{"speaker": "PENDERGAST", "speaker_key": &"pendergast", "portrait": "res://assets/boss/pendergast/pendergast-portrait.png", "text": "Vamos ver se você consegue rebater minhas ordens."},
		],
	},
	&"run_victory": {
		"right_actor": &"pecunia",
		"approach": true,
		"background": "res://assets/narrative/run_cutscenes/fundo-topo-torre.png",
		"lines": [
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "Prefeito Pecúnia? Trago seu pacote, ainda lacrado."},
			{"speaker": "PREFEITO PECÚNIA", "speaker_key": &"pecunia", "portrait": "pecunia", "text": "Obrigado. A torre ainda guarda outros andares."},
			{"speaker": "FAÍSCA", "speaker_key": &"faisca", "portrait": "res://assets/narrative/tutorial/faisca-portrait.png", "text": "Mais andares? Minha bateria não foi avisada."},
			{"speaker": "AMPÈRE", "speaker_key": &"ampere", "portrait": "ampere", "text": "Então a entrega ainda não terminou."},
		],
	},
}


static func get_cutscene(cutscene_id: StringName) -> Dictionary:
	var definition: Variant = CUTSCENES.get(cutscene_id, {})
	if typeof(definition) != TYPE_DICTIONARY:
		return {}
	return (definition as Dictionary).duplicate(true)
