Feature: Pausa

# Sostituisce "* callonce sleep(N)" di Karate 0.9: con Karate 1.x una funzione
# chiamata con callonce non vede le variabili della feature. Con
# "* callonce read('classpath:utils/pausa.feature') { millisecondi: N }"
# la pausa avviene una sola volta per feature, come prima.

Scenario:

* eval java.lang.Thread.sleep(millisecondi)
