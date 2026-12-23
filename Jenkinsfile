pipeline {
  agent any
  options {
    disableConcurrentBuilds()
    buildDiscarder(logRotator(numToKeepStr: '2', artifactNumToKeepStr: '2'))
  }
  environment {
    // Rileva il branch Git corrente
    GIT_BRANCH_NAME = sh(script: 'git rev-parse --abbrev-ref HEAD', returnStdout: true).trim()
    // Rileva la versione del progetto dal pom.xml
    PROJECT_VERSION = sh(script: 'JAVA_HOME=/usr/lib/jvm/java-21-openjdk /opt/apache-maven-3.6.3/bin/mvn help:evaluate -Dexpression=project.version -q -DforceStdout', returnStdout: true).trim()

    JACOCO_EXEC    = "/tmp/jacoco.exec"
    JACOCO_XML     = "target/jacoco.xml"
    JACOCO_HTML    = "target/jacoco-html"
    JACOCO_CSV     = "target/jacoco.csv"

    // Il compose della testsuite sta nel repository (integration-test/docker) e
    // si usa solo tramite src/main/resources/scripts/jenkins.compose.sh, che
    // ne genera il .env dal file delle versioni dei componenti
    // (src/main/resources/db/release-components.env).

    // Cron expression per il check di reset della cache anagrafica (default: ogni 10 secondi per la testsuite)
    CACHE_CHECK_CRON = "0/10 * * * * ?"

    // Bersagli delle analisi che girano ad ambiente vivo (ZAP, accessibilita')
    URL_CONSOLE_LEGACY = "http://localhost:8080/govpay-console"
    URL_CONSOLE_NUOVA   = "http://localhost:10012"
    URL_PORTALE         = "http://localhost:10011"

    // Immagine ufficiale di ZAP: le vecchie owasp/zap2docker-* sono ritirate
    ZAP_IMAGE     = "ghcr.io/zaproxy/zaproxy:stable"
    // gov-a11y installato una volta sulla macchina: clonarlo a ogni build
    // significherebbe riscaricare Chromium ogni volta
    GOV_A11Y_HOME = "/opt/gov-a11y"
    // Screen reader e Lighthouse costano cinque volte il resto: spenti di
    // default, si riaccendono qui quando serve la misura completa.
    A11Y_LIVELLI_COMPLETI = "false"
    NODE_BIN      = "/opt/nodejs/22.14.0/bin/node"
  }
  stages {
    stage('info') {
      steps {
        script {
          echo "================================"
          echo "Pipeline Build Information"
          echo "================================"
          echo "Git Branch: ${env.GIT_BRANCH_NAME}"
          echo "Project Version: ${env.PROJECT_VERSION}"
          echo "Build Number: ${env.BUILD_NUMBER}"
          echo "Job Name: ${env.JOB_NAME}"
          echo "Workspace: ${env.WORKSPACE}"
          echo "================================"
          // Marcatore di provenienza: serve a capire, leggendo il log, QUALE
          // script sta girando. Nel repository esistono anche Jenkinsfile.new e
          // Jenkinsfile.simple, e un job puntato su un altro file - o su un
          // ramo diverso - produce stage che non esistono, che la Stage View
          // mostra come riquadri vuoti perche' li ricorda dalle build
          // precedenti. Se queste righe non compaiono, non e' questo il file in
          // esecuzione.
          echo "SCRIPT: Jenkinsfile con stage zap e accessibilita' (revisione 2026-10-23)"
          sh 'git log -1 --format="COMMIT: %h %ad %s" --date=short -- Jenkinsfile || true'
          sh 'echo "SHA DEL FILE: $(sha256sum Jenkinsfile | cut -c1-16)"'
        }
      }
    }
    stage('cleanup') {
      steps {
        sh 'sh ./src/main/resources/scripts/jenkins.compose.sh down -v || true'
        // Transizione: fino alla 3.11 il compose stava sull'agente, in
        // /etc/govpay/docker/<versione>, con il progetto 'govpay-tools' e gli
        // stessi nomi dei container. Lo si smonta se e' rimasto acceso. Da
        // togliere quando nessun agente lo avra' piu'.
        sh 'sudo docker compose -p govpay-tools down -v || true'
        sh 'sh ./src/main/resources/scripts/jenkins.cleanup.sh'
        sh '/opt/apache-maven-3.6.3/bin/mvn clean'
      }
    }
    stage('build') {
      steps {
	sh 'JAVA_HOME=/usr/lib/jvm/java-21-openjdk /opt/apache-maven-3.6.3/bin/mvn install spotbugs:spotbugs -Denv=installer_template -D"it.govpay.batch.cacheCheck.cron=${CACHE_CHECK_CRON}" -DnvdApiKey=$NVD_API_KEY -DossIndexUsername=$OSS_INDEX_USER -DossIndexPassword=$OSS_INDEX_PASSWORD'
	sh 'sh ./src/main/resources/scripts/jenkins.build.sh'
      }
      post {
        success {
          archiveArtifacts 'src/main/resources/setup/target/*.tgz'
        }
      }
    }
    stage('dependency-check') {
      steps {
		dependencyCheckPublisher pattern: 'target/dependency-check-report.xml'
      }
    }
    stage('spotbugs-analysis') {
      steps {
      	recordIssues sourceCodeRetention: 'LAST_BUILD', tools: [spotBugs(id: 'spotbugs', name: 'SpotBugs', pattern: '**/target/spotbugsXml.xml', useRankAsPriority: true)]
      }
    }
    stage('install') {
      steps {
        sh 'sh ./src/main/resources/scripts/jenkins.install.sh'
        sh 'sudo systemctl start tomcat_ndpsym_jdk25 tomcat_govpay_jdk25'
        sh 'sudo docker start mailhog'
        // .env del compose dal file delle versioni, con la verifica che ogni
        // immagine esista; la copia in target/diagnostica e' il registro dei
        // componenti provati da questo run
        sh 'sh ./src/main/resources/scripts/jenkins.compose.sh env'
        sh 'sh ./src/main/resources/scripts/jenkins.checkimages.sh "prima della pull"'
        sh 'sh ./src/main/resources/scripts/jenkins.compose.sh pull'
        sh 'sh ./src/main/resources/scripts/jenkins.checkimages.sh "dopo la pull"'
        sh 'sh ./src/main/resources/scripts/jenkins.compose.sh up -d'
	    sh 'sh ./src/main/resources/scripts/jenkins.checkgp.sh'
      }
      post {
        always {
          archiveArtifacts artifacts: 'target/diagnostica/testsuite-componenti.env', allowEmptyArchive: true
        }
      }
    }
    stage('test') {
      steps {
        // Karate 1.x richiede almeno Java 17 (Issue #928)
        // I test falliti non fermano Maven (maven.test.failure.ignore): l'esito
        // lo da' il publisher junit del post, che marca la build UNSTABLE.
        // Con il FAILURE di Maven gli stage successivi (zap, accessibilita',
        // sonar, raccolta delle evidenze) non sarebbero eseguiti (Issue #931).
        // Un errore che non sia un test fallito (compilazione, Maven) fa
        // ancora fallire lo stage.
        sh 'cd ./integration-test; JAVA_HOME=/usr/lib/jvm/java-21-openjdk /opt/apache-maven-3.6.3/bin/mvn clean test -Dmaven.test.failure.ignore=true'
      }
      post {
        // Lo smontaggio non sta piu' qui: ZAP e l'analisi di accessibilita'
        // hanno bisogno delle applicazioni vive. Lo fa lo stage 'teardown',
        // con il post della pipeline a garantire che avvenga comunque.
        always {
            junit 'integration-test/target/surefire-reports/*.xml'
            sh 'tar -cvf ./integration-test/target/surefire-reports.tar ./integration-test/target/surefire-reports/ --transform s#./integration-test/target/##'
            sh 'gzip ./integration-test/target/surefire-reports.tar'
            // Karate 1.x scrive i report HTML in karate-reports, non piu' in surefire-reports (Issue #928)
            sh 'tar -czf ./integration-test/target/karate-reports.tar.gz -C ./integration-test/target karate-reports'
            archiveArtifacts 'integration-test/target/surefire-reports.tar.gz, integration-test/target/karate-reports.tar.gz'
        }
      }
    }
    // Le due analisi girano sull'ambiente ancora in piedi, dopo i test e prima
    // dello smontaggio. In sequenza e non in parallelo: la Stage View classica
    // non disegna i log degli stage annidati in un 'parallel', e due riquadri
    // vuoti rendono impossibile capire cosa sia successo. Il parallelo faceva
    // risparmiare la durata della piu' breve delle due; la leggibilita' vale
    // quei minuti.
    //
    // Entrambe marcano la build UNSTABLE invece di farla fallire: al primo giro
    // le segnalazioni sono molte, e una pipeline rossa per cose note smette di
    // essere letta. Si stringe a FAILURE quando il rumore e' sotto controllo.
    // Per lo stesso motivo anche i publisher stanno sotto catchError: un plugin
    // mancante deve far perdere il report, non la build.
    stage('zap') {
      options { timeout(time: 20, unit: 'MINUTES') }
      steps {
        script {
          echo "INIZIO stage zap"
          echo "bersagli: ${env.URL_CONSOLE_LEGACY} | ${env.URL_CONSOLE_NUOVA} | ${env.URL_PORTALE}"
        }
        // L'output va anche su file, archiviato sotto: se la console resta
        // vuota per ragioni di presentazione, la traccia dell'esecuzione resta
        // comunque fra gli artefatti. 'sh -x' stampa ogni comando eseguito.
        catchError(buildResult: 'UNSTABLE', stageResult: 'FAILURE') {
          script {
            sh 'mkdir -p target/diagnostica'
            def esito = sh(script: 'sh -x ./src/main/resources/scripts/jenkins.zap.sh > target/diagnostica/zap.log 2>&1', returnStatus: true)
            sh 'cat target/diagnostica/zap.log'
            if (esito != 0) {
              error "jenkins.zap.sh terminato con codice ${esito}"
            }
          }
        }
        script {
          echo "FINE stage zap"
        }
      }
      post {
        always {
          archiveArtifacts artifacts: 'target/zap/*, target/diagnostica/zap.log', allowEmptyArchive: true
          catchError(buildResult: 'UNSTABLE', stageResult: 'UNSTABLE') {
            publishHTML(target: [reportDir: 'target/zap', reportFiles: 'index.html',
                                 reportName: 'ZAP', keepAll: true, alwaysLinkToLastBuild: true,
                                 allowMissing: true])
          }
        }
      }
    }
    stage('accessibilita') {
      options { timeout(time: 30, unit: 'MINUTES') }
      environment {
        // Credenziale Jenkins di tipo "Username with password": espone
        // GOVPAY_CONSOLE_USR e GOVPAY_CONSOLE_PSW. La mappatura sui nomi che
        // gov-a11y si aspetta (A11Y_<TARGET>_USER/_PASS) la fa lo script:
        // dentro questo blocco le variabili appena definite non sono ancora
        // espandibili in modo affidabile.
        GOVPAY_CONSOLE = credentials('govpay-console')
      }
      steps {
        script {
          echo "INIZIO stage accessibilita'"
          echo "gov-a11y da ${env.GOV_A11Y_HOME}, node da ${env.NODE_BIN}, livelli completi: ${env.A11Y_LIVELLI_COMPLETI}"
        }
        sh 'echo "gov-a11y presente: $([ -f ${GOV_A11Y_HOME}/a11y-scan.mjs ] && echo si || echo NO)"'
        sh 'echo "node eseguibile:   $([ -x ${NODE_BIN} ] && ${NODE_BIN} --version || echo ASSENTE)"'
        sh 'echo "credenziale letta: $([ -n "${GOVPAY_CONSOLE_USR}" ] && echo si || echo NO)"'
        catchError(buildResult: 'UNSTABLE', stageResult: 'FAILURE') {
          script {
            sh 'mkdir -p target/diagnostica'
            def esito = sh(script: 'sh -x ./src/main/resources/scripts/jenkins.a11y.sh > target/diagnostica/a11y.log 2>&1', returnStatus: true)
            sh 'cat target/diagnostica/a11y.log'
            if (esito != 0) {
              error "jenkins.a11y.sh terminato con codice ${esito}"
            }
          }
        }
        script {
          echo "FINE stage accessibilita'"
        }
      }
      post {
        always {
          archiveArtifacts artifacts: 'target/a11y/**, target/diagnostica/a11y.log', allowEmptyArchive: true
          catchError(buildResult: 'UNSTABLE', stageResult: 'UNSTABLE') {
            junit allowEmptyResults: true, testResults: 'target/a11y/*/a11y-junit.xml'
          }
          catchError(buildResult: 'UNSTABLE', stageResult: 'UNSTABLE') {
            recordIssues sourceCodeRetention: 'LAST_BUILD', tools: [sarif(id: 'a11y', name: 'Accessibilita', pattern: 'target/a11y/*/a11y.sarif')]
          }
          catchError(buildResult: 'UNSTABLE', stageResult: 'UNSTABLE') {
            publishHTML(target: [reportDir: 'target/a11y', reportFiles: 'console-legacy/report.html, console-nuova/report.html, portale/report.html',
                                 reportName: 'Accessibilita', keepAll: true, alwaysLinkToLastBuild: true,
                                 allowMissing: true])
          }
        }
      }
    }
    stage('teardown') {
      steps {
        sh 'sh ./src/main/resources/scripts/jenkins.teardown.sh'
      }
    }
    stage('sonarqube-analysis') {
	  steps {
		sh """
          # raccogliamo tutte le classi dei moduli
	      classArgs=\$(find . -type d -path "*/target/classes" \
	                  | sed "s#^#--classfiles #" \
	                  | xargs)

	      # raccogliamo tutte le sorgenti dei moduli
	      srcArgs=\$(find . -type d -path "*/src/main/java" \
	                | sed "s#^#--sourcefiles #" \
	                | xargs)

          JAVA_HOME=/usr/lib/jvm/java-21-openjdk java -jar $JACOCO_CLI report ${JACOCO_EXEC} \$classArgs \$srcArgs --xml ${JACOCO_XML} --html ${JACOCO_HTML} --csv ${JACOCO_CSV}
           """
	    sh """
	    	XML_REPORT=\$(pwd)/${JACOCO_XML}

	    	JAVA_HOME=/usr/lib/jvm/java-21-openjdk /opt/apache-maven-3.6.3/bin/mvn sonar:sonar \\
	    	-Dsonar.projectKey=link-it_govpay -Dsonar.organization=link-it -Dsonar.token=$SONAR_CLOUD_TOKEN \\
	    	-Dsonar.java.source=21 -Dsonar.host.url=https://sonarcloud.io -Dsonar.coverage.jacoco.xmlReportPaths=\${XML_REPORT} \\
	    	-Dsonar.nodejs.executable=/opt/nodejs/22.14.0/bin/node \\
	    	-Dsonar.qualitygate.wait=true
	       """
	  }
	  post {
        always {
		  archiveArtifacts 'target/jacoco.xml'
		}
	  }
	}
	stage('vulnerabilities-collector') {
		steps {
        sh 'sh ./src/main/resources/scripts/jenkins.vulnerabilities-collector.sh'
      }
	}
  }
  post {
    // Rete di sicurezza: finche' lo smontaggio stava nel post 'always' dello
    // stage test, un fallimento dei test lasciava comunque l'ambiente pulito.
    // Spostandolo in uno stage quella garanzia va ricreata qui, altrimenti un
    // errore nelle analisi lascerebbe acceso tutto fino alla build successiva.
    // Lo script e' idempotente: sul percorso felice gira due volte.
    always {
      sh 'sh ./src/main/resources/scripts/jenkins.teardown.sh'
    }
  }
}
