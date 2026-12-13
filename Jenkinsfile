// Jenkins CI pipeline for the Assignment Submission Portal
// Student: Mian Abdullah Jan (FA23-BSE-019)
//
// The pipeline runs ONLY on the Jenkins Agent (label fa23-bse-019-linux).
// The Controller has 0 executors, so it only schedules the work.

pipeline {
    agent { label 'fa23-bse-019-linux' }

    options {
        timestamps()
        skipDefaultCheckout(true)          // we do the checkout ourselves in the Checkout stage
        buildDiscarder(logRotator(numToKeepStr: '50', artifactNumToKeepStr: '50'))
    }

    // Automatic trigger: Jenkins checks GitHub every minute and builds when a new commit is pushed.
    triggers {
        pollSCM('* * * * *')
    }

    environment {
        // The local Flask receiver runs on my Windows PC (outside Docker).
        // host.docker.internal = "the computer that runs Docker", seen from inside a container.
        REPORT_URL = 'http://host.docker.internal:5001/report'
    }

    stages {
        stage('Checkout') {
            steps {
                // Gets exactly the commit that triggered this build
                script {
                    def scmVars = checkout scm
                    env.GIT_COMMIT = scmVars.GIT_COMMIT
                    env.GIT_BRANCH = scmVars.GIT_BRANCH
                    env.GIT_URL    = scmVars.GIT_URL
                }
                sh 'git log -1 --pretty=format:"Checked out commit %H%nAuthor: %an%nMessage: %s%n"'
            }
        }

        stage('Environment Check') {
            steps {
                sh '''
                    {
                      echo "Job name     : $JOB_NAME"
                      echo "Build number : $BUILD_NUMBER"
                      echo "Agent name   : $NODE_NAME"
                      echo "Agent labels : $NODE_LABELS"
                      echo "Container    : $(hostname)"
                      echo "Workspace    : $WORKSPACE"
                      echo "Git commit   : $GIT_COMMIT"
                      echo "Git branch   : $GIT_BRANCH"
                      echo "Python       : $(python3 --version)"
                    } | tee environment.txt
                '''
            }
        }

        stage('Install Dependencies') {
            steps {
                sh '''
                    python3 -m venv .venv
                    . .venv/bin/activate
                    pip install --quiet --upgrade pip
                    pip install --quiet -r requirements.txt
                    pip list | grep -i -E "flask|pytest"
                '''
            }
        }

        stage('Test') {
            steps {
                // catchError: a failed test marks this stage AND the build as FAILURE,
                // but the pipeline continues so the report is still made, archived and sent.
                catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
                    sh '''
                        rm -f results.xml
                        . .venv/bin/activate
                        status=0
                        python -m pytest -v --junitxml=results.xml > pytest-output.txt 2>&1 || status=$?
                        cat pytest-output.txt
                        exit $status
                    '''
                }
            }
        }

        stage('Generate Report') {
            steps {
                sh '.venv/bin/python ci/make_report.py results.xml test-report.json && cat test-report.json'
            }
        }

        stage('Archive Artifacts') {
            steps {
                // Test results page in Jenkins (the build is already FAILURE if tests failed)
                junit allowEmptyResults: true, skipMarkingBuildUnstable: true, testResults: 'results.xml'
                archiveArtifacts artifacts: 'test-report.json, results.xml, pytest-output.txt, environment.txt',
                                 allowEmptyArchive: true, fingerprint: true
            }
        }

        stage('Send Report') {
            steps {
                catchError(buildResult: 'UNSTABLE', stageResult: 'FAILURE') {
                    sh '''
                        curl --fail-with-body --silent --show-error --max-time 30 \
                             -X POST "$REPORT_URL" \
                             -H "Content-Type: application/json" \
                             --data-binary @test-report.json
                        echo
                        echo "Report sent to $REPORT_URL"
                    '''
                }
            }
        }
    }

    post {
        always {
            echo "Build #${env.BUILD_NUMBER} finished on agent ${env.NODE_NAME} with result: ${currentBuild.currentResult}"
        }
    }
}
