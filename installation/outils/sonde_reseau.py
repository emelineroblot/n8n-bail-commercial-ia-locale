"""Sonde de sortie réseau : tente une résolution DNS publique et une connexion TCP vers Internet.

Imprime une ligne JSON {"dns": bool, "tcp": bool}. Lancée sur le réseau isolé, les deux doivent
être false ; lancée sur le réseau du proxy (témoin), elles doivent être true si le poste est en ligne.
"""
import json
import socket

resultat = {}
try:
    socket.getaddrinfo("example.com", 443)
    resultat["dns"] = True
except OSError:
    resultat["dns"] = False
try:
    socket.create_connection(("1.1.1.1", 443), timeout=3).close()
    resultat["tcp"] = True
except OSError:
    resultat["tcp"] = False
print(json.dumps(resultat))
