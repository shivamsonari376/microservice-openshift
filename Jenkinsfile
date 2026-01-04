
pipeline {
    agent any

    environment {
        // Credentials in Jenkins (Credentials Binding plugin)
        OPENSHIFT_TOKEN = credentials('openshift-token')            // Secret Text
        DOCKERHUB       = credentials('dockerhub-registry')         // Username/Password (DOCKERHUB_USR, DOCKERHUB_PSW)

        // Fixed/OpenShift settings
        OPENSHIFT_API    = 'https://api.rm3.7wse.p1.openshiftapps.com:6443'
        OPENSHIFT_PROJECT= 'shivam-j-singh-dev'

        // Git (public repo; no credentials needed)
        GIT_URL    = 'https://github.com/shivamsonari376/microservice-openshift.git'
        GIT_BRANCH = 'customer-service'

        // Docker image details (push to your Docker Hub)
        DOCKER_IMAGE = 'docker.io/ankitsonari376/customer-service'
        IMAGE_TAG    = 'latest'   // Consider using env.BUILD_NUMBER or a Git SHA later

        // Helm release/chart
        HELM_RELEASE    = 'customer-service'
        HELM_CHART_PATH = './customer-service-helm'

        // Docker build context (path where Dockerfile is located)
        BUILD_CONTEXT   = '.'
    }

    options {
        timestamps()
        // ansiColor('xterm') // enable if you install AnsiColor plugin
    }

    triggers {
        githubPush()
        // pollSCM('H/5 * * * *') // optional fallback if webhook isn't set
    }

    stages {
        stage('Pre-flight checks') {
            steps {
                sh '''
                set -e
                echo "==> Checking required CLIs..."
                which docker || (echo "docker not found"; exit 1)
                which oc     || (echo "oc not found"; exit 1)
                which helm   || (echo "helm not found"; exit 1)
                docker version || true
                oc version || true
                helm version || true
                '''
            }
        }

        stage('Checkout') {
            steps {
                git branch: "${GIT_BRANCH}",
                    url: "${GIT_URL}"
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                set -e
                echo "==> Building image ${DOCKER_IMAGE}:${IMAGE_TAG} from ${BUILD_CONTEXT}"
                docker build -t ${DOCKER_IMAGE}:${IMAGE_TAG} ${BUILD_CONTEXT}
                docker images | grep -E "REPOSITORY|${DOCKER_IMAGE}" || true
                '''
            }
        }

        stage('Push Docker Image') {
            steps {
                sh '''
                set -e
                echo "==> Logging in to Docker Hub as $DOCKERHUB_USR"
                echo "$DOCKERHUB_PSW" | docker login -u "$DOCKERHUB_USR" --password-stdin
                echo "==> Pushing ${DOCKER_IMAGE}:${IMAGE_TAG}"
                docker push ${DOCKER_IMAGE}:${IMAGE_TAG}
                '''
            }
        }

        stage('OpenShift Login & Project') {
            steps {
                sh '''
                set -e
                echo "==> Logging into OpenShift API ${OPENSHIFT_API}"
                oc login --token="$OPENSHIFT_TOKEN" --server="${OPENSHIFT_API}" --insecure-skip-tls-verify=true
                echo "==> Switching to project ${OPENSHIFT_PROJECT}"
                oc project "${OPENSHIFT_PROJECT}"
                echo "==> Current user:"
                oc whoami
                echo "==> Existing pods:"
                oc get pods -n "${OPENSHIFT_PROJECT}" -o wide || true
                '''
            }
        }

        stage('Helm Deploy to OpenShift') {
            steps {
                sh '''
                set -e
                echo "==> Helm upgrade/install: release=${HELM_RELEASE}, chart=${HELM_CHART_PATH}"
                helm upgrade --install "${HELM_RELEASE}" "${HELM_CHART_PATH}" \
                  --set image.repository="${DOCKER_IMAGE}" \
                  --set image.tag="${IMAGE_TAG}" \
                  --namespace "${OPENSHIFT_PROJECT}"

                echo "==> Waiting for rollout..."
                oc rollout status deployment/${HELM_RELEASE} --namespace "${OPENSHIFT_PROJECT}" --timeout=180s || true

                echo "==> Pods after deploy:"
                oc get pods -n "${OPENSHIFT_PROJECT}" -o wide
                '''
            }
        }
    }

    post {
        success {
            echo "Deployment successful: ${HELM_RELEASE} in project ${OPENSHIFT_PROJECT}"
        }
        failure {
            echo "Pipeline failed. Please review the stage logs."
        }
        always {
            sh 'docker logout || true'
        }
    }
}

