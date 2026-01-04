
pipeline {
    agent any

    environment {
        OPENSHIFT_TOKEN = credentials('openshift-token')
        DOCKERHUB       = credentials('dockerhub-registry')

        OPENSHIFT_API     = 'https://api.rm3.7wse.p1.openshiftapps.com:6443'
        OPENSHIFT_PROJECT = 'shivam-j-singh-dev'

        GIT_URL    = 'https://github.com/shivamsonari376/microservice-openshift.git'
        GIT_BRANCH = 'order-service'

        DOCKER_IMAGE = 'docker.io/ankitsonari376/order-service'
        IMAGE_TAG    = 'latest'

        HELM_RELEASE    = 'order-service'
        HELM_CHART_PATH = './order-service-helm'

        BUILD_CONTEXT   = '.'
    }

    options { timestamps() }
    triggers { githubPush() }

    stages {
        stage('Pre-flight checks') {
            steps {
                sh '''
                set -e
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
                git branch: "${GIT_BRANCH}", url: "${GIT_URL}"
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                set -e
                echo "==> Building image ${DOCKER_IMAGE}:${IMAGE_TAG} from ${BUILD_CONTEXT}"
                docker build -t ${DOCKER_IMAGE}:${IMAGE_TAG} ${BUILD_CONTEXT}
                '''
            }
        }

        stage('Push Docker Image') {
            steps {
                sh '''
                set -e
                echo "$DOCKERHUB_PSW" | docker login -u "$DOCKERHUB_USR" --password-stdin
                docker push ${DOCKER_IMAGE}:${IMAGE_TAG}
                '''
            }
        }

        stage('OpenShift Login & Project') {
            steps {
                sh '''
                set -e
                oc login --token="$OPENSHIFT_TOKEN" --server="${OPENSHIFT_API}" --insecure-skip-tls-verify=true
                oc project "${OPENSHIFT_PROJECT}"
                oc whoami
                '''
            }
        }

        stage('Helm Deploy to OpenShift') {
            steps {
                sh '''
                set -e
                helm upgrade --install "${HELM_RELEASE}" "${HELM_CHART_PATH}" \
                  --set image.repository="${DOCKER_IMAGE}" \
                  --set image.tag="${IMAGE_TAG}" \
                  --namespace "${OPENSHIFT_PROJECT}"

                oc rollout status deployment/${HELM_RELEASE} --namespace "${OPENSHIFT_PROJECT}" --timeout=180s || true
                oc get pods -n "${OPENSHIFT_PROJECT}" -o wide
                '''
            }
        }
    }

    post {
        always { sh 'docker logout || true' }
        success { echo "Deployment successful: ${HELM_RELEASE} in project ${OPENSHIFT_PROJECT}" }
        failure { echo "Pipeline failed. Please review the stage logs." }
    }
}

