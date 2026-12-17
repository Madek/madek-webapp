// Adds a tooltip to people whose name exists more than once

import React from 'react'
import PropTypes from 'prop-types'
import t from '../../lib/i18n-translate.js'
import Tooltipped from './Tooltipped.jsx'

const NamesakesHint = ({ person, children }) =>
  person.has_namesakes ? (
    <Tooltipped text={t('meta_data_person_has_namesakes')} id={`${person.uuid}_namesakes`}>
      {children}
    </Tooltipped>
  ) : (
    children
  )

NamesakesHint.propTypes = {
  person: PropTypes.shape({
    uuid: PropTypes.string,
    has_namesakes: PropTypes.bool
  }).isRequired,
  children: PropTypes.element.isRequired
}

export default NamesakesHint
