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
     - `README <https://github.com/link-it/govpay-aca-batch/blob/3.11.x/README.md>`__
   * - govpay-fdr-batch
     - `README <https://github.com/link-it/govpay-fdr-batch/blob/3.11.x/README.md>`__
   * - govpay-rt-batch
     - `README <https://github.com/link-it/govpay-rt-batch/blob/3.11.x/README.md>`__
   * - govpay-iban-batch
     - `README <https://github.com/link-it/govpay-iban-batch/blob/3.11.x/README.md>`__
   * - govpay-maggioli-jppa
     - `README <https://github.com/link-it/govpay-maggioli-jppa/blob/3.11.x/README.md>`__
   * - govpay-notify-batch
     - `README <https://github.com/link-it/govpay-notify-batch/blob/3.11.x/README.md>`__
   * - govpay-stampe-api
     - `README <https://github.com/link-it/govpay-stampe-api/blob/3.11.x/README.md>`__
   * - govpay-portal-api
     - `README <https://github.com/link-it/govpay-portal-api/blob/3.11.x/README.md>`__

.. toctree::
   :caption: Componenti documentati:
   :maxdepth: 2

   gde/index
