// Copyright (c) 2015-present Mattermost, Inc. All Rights Reserved.
// See LICENSE.txt for license information.

import React from 'react';
import {useIntl} from 'react-intl';

import LexocratesLogo from '../../../images/lexocrates-logo.png';

export default function LoginGitlabIcon(props: React.HTMLAttributes<HTMLSpanElement>) {
    const {formatMessage} = useIntl();

    return (
        <span {...props}>
            <svg
                width='18'
                height='18'
                viewBox='0 0 18 18'
                fill='none'
                xmlns='http://www.w3.org/2000/svg'
                aria-label={formatMessage({id: 'generic_icons.login.gitlab', defaultMessage: 'Lexocrates Icon'})}
            >
                <image
                    href={LexocratesLogo}
                    xlinkHref={LexocratesLogo}
                    x='0'
                    y='0'
                    width='18'
                    height='18'
                    preserveAspectRatio='xMidYMid meet'
                />
            </svg>
        </span>
    );
}

