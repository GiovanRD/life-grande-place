class_name PairRelais
extends MultiplayerPeerExtension
## Connexion au relais LIFE : jouer par Internet avec un code de cinq caractères, sans rien ouvrir sur sa box. Pour Godot,
## c'est un pair réseau comme un autre ; l'hôte est le serveur (numéro 1) et les invités ne parlent qu'à lui.
##
## Tout passe par une connexion TCP. Chaque message : sa taille (4 octets), puis un octet qui dit ce qu'il est.

enum {HEBERGER = 1, REJOINDRE = 2, ENVOI = 3, RECU = 4, ARRIVEE = 5, DEPART = 6, FERMEE = 7, EXPULSER = 8, PING = 9, PRET = 0x10, ERREUR = 0x11}

const VERSION := 1                     # du protocole du relais
const TAILLE_MAX := 64 * 1024
const PING_TOUTES := 5000              # millisecondes
const PATIENCE := 10000

var code := ""                         # donné par le relais à l'hôte, ou celui qu'on rejoint
var souci := ""                        # pourquoi la connexion s'est arrêtée

var _tcp := StreamPeerTCP.new()
var _hote := false
var _id := 0
var _etat := MultiplayerPeer.CONNECTION_DISCONNECTED
var _demande := PackedByteArray()      # à envoyer dès que la ligne est ouverte
var _recu := PackedByteArray()
var _paquets: Array[Array] = []        # [de qui, canal, mode, données]
var _pairs := {}
var _cible := 0
var _canal := 0
var _mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _ferme := false
var _debut := 0
var _dernier_ping := 0


func heberger(adresse: String, port: int) -> Error:
	_hote = true
	_id = 1
	_demande = PackedByteArray([HEBERGER, VERSION])
	return _appeler(adresse, port)


func rejoindre(adresse: String, port: int, code_: String) -> Error:
	_id = randi_range(2, 0x7FFFFFFE)
	code = code_
	var b := StreamPeerBuffer.new()
	b.put_u8(REJOINDRE)
	b.put_u8(VERSION)
	b.put_32(_id)
	b.put_data(code.to_ascii_buffer())
	_demande = b.data_array
	return _appeler(adresse, port)


func _appeler(adresse: String, port: int) -> Error:
	var e := _tcp.connect_to_host(adresse, port)
	if e == OK:
		_etat = MultiplayerPeer.CONNECTION_CONNECTING
		_debut = Time.get_ticks_msec()
	return e


func _poll() -> void:
	if _etat == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_tcp.poll()
	var ici := Time.get_ticks_msec()
	if _etat == MultiplayerPeer.CONNECTION_CONNECTING and ici - _debut > PATIENCE:
		_perdre("Le serveur de LIFE ne répond pas.")
		return
	match _tcp.get_status():
		StreamPeerTCP.STATUS_CONNECTING:
			return
		StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE:
			_perdre("Le serveur de LIFE est injoignable." if _etat == MultiplayerPeer.CONNECTION_CONNECTING else "La connexion est perdue.")
			return
	if not _demande.is_empty():
		_tcp.set_no_delay(true)
		_ecrire(_demande)
		_demande = PackedByteArray()
	var n := _tcp.get_available_bytes()
	if n > 0:
		var r := _tcp.get_data(n)
		if r[0] == OK:
			_recu.append_array(r[1])
	_lire()
	if ici - _dernier_ping > PING_TOUTES:
		_dernier_ping = ici
		_ecrire(PackedByteArray([PING]))


func _lire() -> void:
	var ou := 0
	while _etat != MultiplayerPeer.CONNECTION_DISCONNECTED and _recu.size() - ou >= 4:
		var taille := _recu.decode_u32(ou)
		if taille < 1 or taille > TAILLE_MAX + 16:
			_perdre("Le serveur a envoyé une réponse illisible.")
			return
		if _recu.size() - ou < 4 + taille:
			break
		_traiter(_recu.slice(ou + 4, ou + 4 + taille))
		ou += 4 + taille
	_recu = _recu.slice(ou)


func _traiter(m: PackedByteArray) -> void:
	match m[0]:
		RECU:
			if m.size() >= 7 and _etat == MultiplayerPeer.CONNECTION_CONNECTED:
				var de := m.decode_s32(1)
				if _pairs.has(de):
					_paquets.append([de, m[5], clampi(m[6], 0, 2), m.slice(7)])
		PRET:
			code = m.slice(1).get_string_from_ascii()
			_etat = MultiplayerPeer.CONNECTION_CONNECTED
			if not _hote:
				_pairs[1] = true
				peer_connected.emit(1)
		ERREUR:
			_perdre(m.slice(1).get_string_from_utf8().left(120))
		ARRIVEE:
			if _hote and m.size() >= 5:
				var id := m.decode_s32(1)
				if _ferme:
					_expulser(id)
				elif id > 1 and not _pairs.has(id):
					_pairs[id] = true
					peer_connected.emit(id)
		DEPART:
			if _hote and m.size() >= 5 and _pairs.erase(m.decode_s32(1)):
				peer_disconnected.emit(m.decode_s32(1))
		FERMEE:
			_perdre("L'hôte a fermé le salon.")


func _perdre(pourquoi: String) -> void:
	if souci == "":
		souci = pourquoi
	var parti := _pairs.keys() if _etat == MultiplayerPeer.CONNECTION_CONNECTED else []
	_close()
	for id: int in parti:
		peer_disconnected.emit(id)


func _ecrire(contenu: PackedByteArray) -> void:
	if _tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		var tete := PackedByteArray([0, 0, 0, 0])
		tete.encode_u32(0, contenu.size())
		_tcp.put_data(tete + contenu)


func _expulser(id: int) -> void:
	var b := PackedByteArray([EXPULSER, 0, 0, 0, 0])
	b.encode_s32(1, id)
	_ecrire(b)


# --- Ce que Godot demande à un pair ----------------------------------------------------------------------------------------------

func _put_packet_script(donnees: PackedByteArray) -> Error:
	if _etat != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if donnees.size() > TAILLE_MAX:
		return ERR_OUT_OF_MEMORY
	var tete := PackedByteArray([ENVOI, 0, 0, 0, 0, _canal, _mode])
	tete.encode_s32(1, _cible if _hote else 1)
	_ecrire(tete + donnees)
	return OK


func _get_available_packet_count() -> int:
	return _paquets.size()


func _get_packet_script() -> PackedByteArray:
	return _paquets.pop_front()[3] if not _paquets.is_empty() else PackedByteArray()


func _get_packet_peer() -> int:
	return _paquets[0][0] if not _paquets.is_empty() else 0


func _get_packet_channel() -> int:
	return _paquets[0][1] if not _paquets.is_empty() else 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return _paquets[0][2] if not _paquets.is_empty() else MultiplayerPeer.TRANSFER_MODE_RELIABLE


func _get_max_packet_size() -> int:
	return TAILLE_MAX


func _set_transfer_channel(canal: int) -> void:
	_canal = clampi(canal, 0, 255)


func _get_transfer_channel() -> int:
	return _canal


func _set_transfer_mode(mode: MultiplayerPeer.TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _mode


func _set_target_peer(pair: int) -> void:
	_cible = pair


func _is_server() -> bool:
	return _hote


func _is_server_relay_supported() -> bool:
	return false


func _get_unique_id() -> int:
	return _id


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return _etat


func _set_refuse_new_connections(oui: bool) -> void:
	_ferme = oui


func _is_refusing_new_connections() -> bool:
	return _ferme


func _disconnect_peer(pair: int, _force: bool) -> void:
	if _hote and _pairs.erase(pair):
		_expulser(pair)
		peer_disconnected.emit(pair)


func _close() -> void:
	_etat = MultiplayerPeer.CONNECTION_DISCONNECTED
	_tcp.disconnect_from_host()
	_paquets.clear()
	_pairs.clear()
