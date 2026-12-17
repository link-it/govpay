.. _govpay_componenti:

==========
Componenti
==========

Alcune funzionalità di GovPay sono svolte da componenti distribuiti
separatamente dal core, ciascuno con un proprio repository, proprie release e
una propria immagine Docker. Lo scopo di ogni componente e cosa va configurato
in GovPay perché funzioni sono riassunti in :ref:`inst_componenti_aggiuntivi`;
i componenti minimi necessari sono elencati in :ref:`inst_ambiente`.

Questa sezione raccoglie la documentazione d'uso dei singoli componenti:
dispiegamento, configurazione, esecuzione in container ed esempi di utilizzo.

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Componente
     - Documentazione
   * - govpay-gde-api
     - :ref:`componenti_gde`
   * - govpay-aca-batch
     - :ref:`componenti_aca`
   * - govpay-fdr-batch
     - :ref:`componenti_fdr`
   * - govpay-rt-batch
     - :ref:`componenti_rt`
   * - govpay-iban-batch
     - :ref:`componenti_iban`
   * - govpay-maggioli-jppa
     - :ref:`componenti_maggioli`
   * - govpay-notify-batch
     - `README <https://github.com/link-it/govpay-notify-batch/blob/3.10.x/README.md>`__
   * - govpay-stampe-api
     - `README <https://github.com/link-it/govpay-stampe-api/blob/3.10.x/README.md>`__
   * - govpay-portal-api
     - `README <https://github.com/link-it/govpay-portal-api/blob/3.10.x/README.md>`__

.. toctree::
   :caption: Componenti documentati:
   :maxdepth: 2

   gde/index
   aca/index
   fdr/index
   rt/index
   iban/index
   maggioli/index
